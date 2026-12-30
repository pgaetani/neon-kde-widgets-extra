# SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
# SPDX-License-Identifier: GPL-3.0-or-later

import os
import signal
import socket
import subprocess
import sys
import tempfile
import time
import unittest

from common import ROOT, load

SCRIPT = "neon-visualizer/contents/code/stream.py"
stream = load(SCRIPT)


class Widget:
    """The widget's side of the connection: a very small WebSocket server."""

    def __init__(self):
        self.listener = socket.create_server(("127.0.0.1", 0))
        self.listener.settimeout(10)
        self.port = self.listener.getsockname()[1]

    def accept(self):
        self.peer, _ = self.listener.accept()
        self.peer.settimeout(10)
        self.file = self.peer.makefile("rb")
        while self.file.readline() != b"\r\n":
            pass
        self.peer.sendall(b"HTTP/1.1 101 Switching Protocols\r\n\r\n")

    def read(self):
        first, size = self.file.read(2)
        assert first == 0x81 and size & 0x80, "not a masked text message"
        size &= 0x7F
        if size == 126:
            size = int.from_bytes(self.file.read(2), "big")
        mask = self.file.read(4)
        return bytes(b ^ mask[i % 4] for i, b in enumerate(self.file.read(size))).decode()

    def close(self):
        self.file.close()
        self.peer.close()
        self.listener.close()


class Stream(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.bin = folder.name
        self.widget = Widget()

    def start(self, cava, *args):
        if cava:
            path = os.path.join(self.bin, "cava")
            with open(path, "w") as file:
                file.write("#!/bin/sh\n" + cava)
            os.chmod(path, 0o755)
        process = subprocess.Popen([sys.executable, "-I", ROOT / SCRIPT, f"--port={self.widget.port}", *args],
                                   env={**os.environ, "NEON_TOKEN": "abc",
                                        "PATH": self.bin + (":/usr/bin:/bin" if cava else "")})
        self.addCleanup(process.wait)
        self.addCleanup(process.kill)
        return process

    def test_frames(self):
        process = self.start("while :; do echo '0;500;1000;2000;'; sleep 0.05; done", "--bands=4")
        self.widget.accept()
        self.assertEqual(self.widget.read(), "abc")
        self.assertEqual(self.widget.read(), "0 500 1000 1000|0 500 1000 1000")
        self.widget.close()
        self.assertEqual(process.wait(5), 0)

    def test_token_stays_private(self):
        process = self.start('echo "$NEON_TOKEN;1;"; sleep 5', "--bands=2")
        self.widget.accept()
        self.assertEqual(self.widget.read(), "abc")
        with open(f"/proc/{process.pid}/cmdline") as arguments:
            self.assertNotIn("abc", arguments.read())
        # Had cava got it too, its first line wouldn't be two numbers
        self.widget.peer.settimeout(1)
        with self.assertRaises(TimeoutError):
            self.widget.read()

    def test_many_bands_need_a_longer_header(self):
        self.start("while :; do echo '" + "1000;" * 128 + "'; sleep 0.05; done", "--bands=128")
        self.widget.accept()
        self.widget.read()
        self.assertEqual(len(self.widget.read().split("|")[0].split()), 128)
        self.widget.close()

    def test_cava_ends_with_the_widget(self):
        process = self.start(f"echo $$ > {self.bin}/pid; exec sleep 60", "--bands=4")
        self.widget.accept()
        for _ in range(50):
            if os.path.exists(self.bin + "/pid") and os.path.getsize(self.bin + "/pid"):
                break
            time.sleep(0.1)
        with open(self.bin + "/pid") as file:
            pid = int(file.read())
        process.send_signal(signal.SIGTERM)
        process.wait(5)
        self.widget.close()
        with self.assertRaises(ProcessLookupError):
            os.kill(pid, 0)

    def test_exit_codes(self):
        for cava, args, code in ((None, [], 3), ("exit 1", [], 4), ("exit 1", ["--source=no.such.device"], 5)):
            with self.subTest(code):
                process = self.start(cava, *args)
                if code != 5:
                    self.widget.accept()
                self.assertEqual(process.wait(10), code)

    def test_parse(self):
        self.assertEqual(stream.parse(b"1;2;3;\r", 3), [1, 2, 3])
        self.assertEqual(stream.parse(b"-5;9999;", 2), [0, 1000])
        for line in (b"", b"1;2;", b"a;b;c;"):
            self.assertIsNone(stream.parse(line, 3))

    def test_peaks_hold_then_fall(self):
        peaks = stream.Peaks(1)
        self.assertEqual(peaks.update([800], 10.0), [800])
        self.assertEqual(peaks.update([0], 10.1), [800])
        self.assertLess(peaks.update([0], 10.6)[0], 800)
        for i in range(100):
            low = peaks.update([0], 11 + i / 10)
        self.assertEqual(low, [0])


if __name__ == "__main__":
    unittest.main()
