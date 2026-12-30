#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
# SPDX-License-Identifier: GPL-3.0-or-later

"""Run cava and pass its bars on to the widget over a local WebSocket.

    NEON_TOKEN=T stream.py --port N [--bands N] [--fps N] ...

Plasma can only read a command's output once it has ended, so this keeps cava
running and sends every new frame to the socket the widget listens on. It ends,
and cava with it, as soon as the widget closes the socket or disappears.
Uses only Python's standard library.

Message: "<bar> <bar> ...|<peak> <peak> ...", each 0..1000. Frames that look the
same as the one before are left out, so silence sends nothing.

Exit codes: 3 cava is missing, 4 cava ended by itself, 5 no such audio device.
"""

import argparse
import base64
import os
import selectors
import signal
import socket
import struct
import subprocess
import sys
import time

FULL = 1000                     # value of a full bar
PEAK_HOLD = 0.35                # seconds a peak stays before it falls
PEAK_GRAVITY = 1.8 * FULL       # per second squared
SLEEP_AFTER = 5                 # seconds of silence until cava stops working


def arguments():
    parser = argparse.ArgumentParser()
    parser.add_argument("--port", type=int, required=True)
    parser.add_argument("--source", default="")         # "" = whatever is playing
    parser.add_argument("--bands", type=int, default=40)
    parser.add_argument("--fps", type=int, default=60)
    parser.add_argument("--smoothing", type=int, default=77)
    parser.add_argument("--low", type=int, default=50)  # Hz
    parser.add_argument("--high", type=int, default=10000)
    parser.add_argument("--stereo", action="store_true")
    return parser.parse_args()


def connect(port):
    """Open a WebSocket to the widget."""
    sock = socket.create_connection(("127.0.0.1", port), timeout=5)
    key = base64.b64encode(os.urandom(16)).decode()
    sock.sendall((f"GET / HTTP/1.1\r\nHost: 127.0.0.1:{port}\r\n"
                  "Upgrade: websocket\r\nConnection: Upgrade\r\n"
                  f"Sec-WebSocket-Key: {key}\r\nSec-WebSocket-Version: 13\r\n\r\n").encode())
    reply = b""
    while b"\r\n\r\n" not in reply:
        chunk = sock.recv(4096)
        if not chunk or len(reply) > 16384:
            raise OSError("no WebSocket reply")
        reply += chunk
    if b" 101 " not in reply.split(b"\r\n", 1)[0]:
        raise OSError("WebSocket refused")
    return sock


def send(sock, text):
    data = text.encode()
    size = len(data)
    head = bytes([0x81, 0x80 | size]) if size < 126 else b"\x81\xfe" + struct.pack(">H", size)
    # Clients have to mask what they send; an all-zero mask leaves it unchanged
    sock.sendall(head + b"\0\0\0\0" + data)


def device_exists(name):
    """cava doesn't notice a missing device: it would listen to the default microphone."""
    try:
        listing = subprocess.run(["pactl", "list", "short", "sources"], capture_output=True,
                                 text=True, timeout=5).stdout
    except (OSError, subprocess.TimeoutExpired):
        return False
    return any(line.split("\t")[1:2] == [name] for line in listing.splitlines())


def start_cava(args):
    # Listening to an output isn't a recording, so it needs no microphone indicator
    is_output = not args.source or args.source.endswith(".monitor")
    config = f"""[general]
framerate={args.fps}
bars={args.bands}
lower_cutoff_freq={args.low}
higher_cutoff_freq={args.high}
sleep_timer={SLEEP_AFTER}
[input]
method=pipewire
source={args.source or "auto"}
active=0
remix=1
virtual={int(is_output)}
[output]
method=raw
raw_target=/dev/stdout
data_format=ascii
ascii_max_range={FULL}
channels={"stereo" if args.stereo else "mono"}
[smoothing]
noise_reduction={args.smoothing}
"""
    # A file in memory: nothing to clean up
    fd = os.memfd_create("cava-config")
    os.write(fd, config.encode())
    env = os.environ | {"PIPEWIRE_PROPS": "{ node.dont-fallback = true }"}
    return subprocess.Popen(["cava", "-p", f"/proc/self/fd/{fd}"], pass_fds=[fd], env=env,
                            stdin=subprocess.DEVNULL, stdout=subprocess.PIPE)


class Peaks:
    """The markers that stay at a bar's highest level for a moment, then drop."""

    def __init__(self, count):
        self.level = [0.0] * count
        self.since = [0.0] * count
        self.last = 0.0

    def update(self, bars, now):
        step = min(0.1, now - self.last)
        self.last = now
        for i, bar in enumerate(bars):
            falling = now - self.since[i] - PEAK_HOLD
            if falling > 0:
                self.level[i] -= PEAK_GRAVITY * falling * step
            if bar >= self.level[i]:
                self.level[i] = bar
                self.since[i] = now
        return [round(p) for p in self.level]


def parse(line, count):
    """The bars in one line of cava's output, or None if it's something else."""
    try:
        bars = [min(FULL, max(0, int(v))) for v in line.strip().strip(b";").split(b";")]
    except ValueError:
        return None
    return bars if len(bars) == count else None


def forward(sock, cava, count):
    """Pass frames on until either side ends. Returns the exit code."""
    peaks, sent, rest = Peaks(count), "", b""
    with selectors.DefaultSelector() as selector:
        selector.register(sock, selectors.EVENT_READ)
        selector.register(cava.stdout, selectors.EVENT_READ)
        while True:
            ready = [key.fileobj for key, _ in selector.select()]
            if sock in ready:
                data = sock.recv(4096)
                if not data or data[0] & 0x0F == 8:     # closed by the widget
                    return 0
            if cava.stdout in ready:
                data = os.read(cava.stdout.fileno(), 65536)
                if not data:
                    return 4
                # Only the newest frame counts if Plasma was busy for a moment
                *lines, rest = (rest + data).split(b"\n")
                bars = parse(lines[-1], count) if lines else None
                if bars is None:
                    continue
                message = "|".join(" ".join(map(str, part)) for part in (bars, peaks.update(bars, time.monotonic())))
                if message != sent:
                    send(sock, message)
                    sent = message


def main():
    args = arguments()
    if args.source and (not args.source.isprintable() or not device_exists(args.source)):
        return 5
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    cava = None
    try:
        with connect(args.port) as sock:
            send(sock, os.environ.pop("NEON_TOKEN", ""))    # the widget only listens to its own script
            cava = start_cava(args)
            return forward(sock, cava, args.bands)
    except FileNotFoundError:
        return 3
    except OSError:             # the widget is gone
        return 0
    finally:
        if cava:
            cava.kill()
            cava.wait()


if __name__ == "__main__":
    sys.exit(main())
