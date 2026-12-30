#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
# SPDX-License-Identifier: GPL-3.0-or-later

"""Check whether services are up, remember it, and print the results as one line of JSON.

    check.py [--period 3h|24h|7d|30d] [--timeout SECONDS] [--any-certificate] TARGET...

A target is http://… or https://…, tcp://host:port, or ping://host.

Runs as its own process so that hanging servers can't hold up Plasma. Everything is
checked at the same time. A check that fails is repeated once before it counts, so that
one lost packet isn't an outage. While this computer itself has no network, failures
don't count at all. Uses only Python's standard library, and the `ping` command.

Output: {"checkedAt", "historyError", "firstBar", "barSeconds", "services": [{"target", "up",
"error", "ms", "since", "checked", "uptime", "bars": [[checks, successes, average ms], ...]}]}, in
the order the targets were given. Times are Unix timestamps. "up" is null if this check
says nothing about the service. "since" is when it last went up or down, "checked" when
it was last checked, whatever the result, and "uptime" is a percentage of the checks in
the period, null if there were none.
"""

import argparse
import http.client
import json
import os
import re
import socket
import sqlite3
import ssl
import subprocess
import sys
import threading
import time
import urllib.error
import urllib.parse
import urllib.request

USER_AGENT = "neon-uptime/0.1.0 (+https://github.com/pgaetani/neon-kde-widgets-extra)"
RETRY_AFTER = 1                 # seconds
SLOT = 300                      # seconds; the history is kept as totals per slot
KEEP = 32 * 86400               # seconds of history
# Period -> number of bars in the graph, and the seconds each one covers
PERIODS = {"3h": (36, 300), "24h": (48, 1800), "7d": (42, 14400), "30d": (30, 86400)}
# Answers that are errors to a browser, but show that the service works: it wants a login
ALIVE = {401, 403}


class Down(Exception):
    """The service doesn't work. Its text is the reason shown in the widget."""


class Unknown(Exception):
    """The check itself couldn't be done, which says nothing about the service."""


# ---------- checks: return the response time in ms ----------

class WebOnly(urllib.request.HTTPRedirectHandler):
    """Follows redirects, but not to ftp:, which urllib allows as well."""

    def redirect_request(self, request, reply, code, message, headers, url):
        if not re.match(r"https?://", url, re.I):
            raise Down("BAD_REPLY")
        return super().redirect_request(request, reply, code, message, headers, url)


def check_http(url, timeout, context):
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT, "Cache-Control": "no-cache"})
    opener = urllib.request.build_opener(urllib.request.HTTPSHandler(context=context), WebOnly)
    start = time.monotonic()
    try:
        # Returns once the headers are in; the page itself isn't needed
        opener.open(request, timeout=timeout).close()
    except urllib.error.HTTPError as error:
        error.close()
        if error.code not in ALIVE:
            raise Down(f"HTTP_{error.code}") from None
    return (time.monotonic() - start) * 1000


def check_tcp(host, port, timeout):
    start = time.monotonic()
    socket.create_connection((host, port), timeout).close()
    return (time.monotonic() - start) * 1000


def check_ping(host, timeout):
    try:
        reply = subprocess.run(["ping", "-n", "-c", "1", "-W", str(timeout), host], capture_output=True,
                               text=True, errors="replace", timeout=timeout + 2, stdin=subprocess.DEVNULL,
                               env={**os.environ, "LC_ALL": "C"})
    except FileNotFoundError:
        raise Unknown("PING_MISSING") from None
    except subprocess.TimeoutExpired:
        raise Down("TIMEOUT") from None
    if reply.returncode == 0:
        found = re.search(r"time[=<]([\d.]+)", reply.stdout)
        return float(found.group(1)) if found else 0.0
    problem = reply.stderr.lower()
    if "not permitted" in problem or "permission denied" in problem:
        raise Unknown("PING_NOT_ALLOWED")
    if "not known" in problem or "name resolution" in problem or "no address" in problem:
        raise Down("HOST_NOT_FOUND")
    raise Down("UNREACHABLE" if "unreachable" in (reply.stdout + problem).lower() else "NO_REPLY")


def check(target, timeout, context):
    try:
        parts = urllib.parse.urlsplit(target)
        host, port = parts.hostname, parts.port
    except ValueError:
        raise Unknown("BAD_ADDRESS") from None
    # A host starting with "-" would be an option to ping
    if not host or host.startswith("-"):
        raise Unknown("BAD_ADDRESS")
    if parts.scheme in ("http", "https"):
        return check_http(target, timeout, context)
    if parts.scheme == "tcp" and port:
        return check_tcp(host, port, timeout)
    if parts.scheme == "ping":
        return check_ping(host, timeout)
    raise Unknown("BAD_ADDRESS")


def reason_for(error):
    if isinstance(error, Down):
        return str(error)
    reason = getattr(error, "reason", error)
    if isinstance(reason, TimeoutError):
        return "TIMEOUT"
    if isinstance(reason, socket.gaierror):
        return "HOST_NOT_FOUND"
    if isinstance(reason, ssl.SSLCertVerificationError):
        return "BAD_CERTIFICATE"
    if isinstance(reason, ssl.SSLError):
        return "TLS_ERROR"
    if isinstance(reason, ConnectionRefusedError):
        return "REFUSED"
    if isinstance(reason, OSError):
        return "UNREACHABLE"
    return "BAD_REPLY"


def has_network():
    """Whether there's a default route, over IPv4 or IPv6."""
    try:
        with open("/proc/net/route") as routes:
            if any(f[1] == "00000000" and f[7] == "00000000" for f in map(str.split, list(routes)[1:])):
                return True
    except (OSError, IndexError):
        return True             # can't tell
    try:
        with open("/proc/net/ipv6_route") as routes:
            return any(f[0] == "0" * 32 and f[1] == "00" and f[9] != "lo" for f in map(str.split, routes))
    except (OSError, IndexError):
        return False            # no IPv6


def check_twice(target, timeout, context):
    """(up, response time, reason), with up None if it's unknown."""
    for last in (False, True):
        try:
            return True, check(target, timeout, context), ""
        except Unknown as error:
            return None, None, str(error)
        except (UnicodeError, http.client.InvalidURL):
            return None, None, "BAD_ADDRESS"
        except Exception as error:      # one odd reply must not cost the others
            if last:
                return (False, None, reason_for(error)) if has_network() else (None, None, "NO_NETWORK")
        time.sleep(RETRY_AFTER)


def check_all(targets, timeout, context):
    results = {}
    lock = threading.Lock()

    def work(target):
        result = check_twice(target, timeout, context)
        with lock:
            results[target] = result

    # Daemon threads: a stuck one (e.g. in a DNS lookup) doesn't delay the exit
    threads = [threading.Thread(target=work, args=(t,), daemon=True) for t in targets]
    end = time.monotonic() + 2 * timeout + RETRY_AFTER + 2
    for thread in threads:
        thread.start()
    for thread in threads:
        thread.join(max(0, end - time.monotonic()))
    late = (False, None, "TIMEOUT") if has_network() else (None, None, "NO_NETWORK")
    with lock:
        return {t: results.get(t, late) for t in targets}


# ---------- history ----------

def open_history():
    # The specification says to ignore paths that aren't absolute
    base = os.environ.get("XDG_STATE_HOME", "")
    if not os.path.isabs(base):
        base = os.path.expanduser("~/.local/state")
    folder = os.path.join(base, "neon-uptime")
    os.makedirs(folder, mode=0o700, exist_ok=True)
    # The timeout is for other widgets writing at the same moment
    db = sqlite3.connect(os.path.join(folder, "history.db"), timeout=4)
    db.executescript("""
        CREATE TABLE IF NOT EXISTS slots (
            target TEXT, start INTEGER, checks INTEGER, successes INTEGER, ms REAL,
            PRIMARY KEY (target, start)) WITHOUT ROWID;
        CREATE TABLE IF NOT EXISTS state (
            target TEXT PRIMARY KEY, up INTEGER, since INTEGER, checked INTEGER) WITHOUT ROWID;
    """)
    return db


def record(db, results, now):
    with db:
        for target, (up, ms, _) in results.items():
            if up is None:
                continue
            db.execute("""INSERT INTO slots VALUES (?1, ?2, 1, ?3, ?4) ON CONFLICT DO UPDATE SET
                          checks = checks + 1, successes = successes + ?3, ms = ms + ?4""",
                       (target, now - now % SLOT, int(up), ms or 0))
            db.execute("""INSERT INTO state VALUES (?1, ?2, ?3, ?3) ON CONFLICT DO UPDATE SET
                          since = CASE WHEN up = ?2 THEN since ELSE ?3 END, up = ?2, checked = ?3""",
                       (target, int(up), now))
        db.execute("DELETE FROM slots WHERE start < ?", (now - KEEP,))
        db.execute("DELETE FROM state WHERE checked < ?", (now - KEEP,))


def first_bar(period, now):
    """Start of the first bar. Bars start at round local times, so days are calendar days."""
    count, seconds = PERIODS[period]
    offset = time.localtime(now).tm_gmtoff
    return (now + offset) // seconds * seconds - offset - (count - 1) * seconds


def read_bars(db, target, period, start):
    count, seconds = PERIODS[period]
    bars = [[0, 0, None] for _ in range(count)]
    for index, checks, successes, ms in db.execute(
            """SELECT (start - ?2) / ?3 AS bar, SUM(checks), SUM(successes), SUM(ms) FROM slots
               WHERE target = ?1 AND start >= ?2 GROUP BY bar""", (target, start, seconds)):
        if index < count:       # else: the clock was set back
            bars[index] = [checks, successes, round(ms / successes, 1) if successes else None]
    return bars


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--period", choices=PERIODS, default="24h")
    parser.add_argument("--timeout", type=int, default=5)
    parser.add_argument("--any-certificate", action="store_true")
    parser.add_argument("targets", nargs="+")
    options = parser.parse_args()

    context = ssl.create_default_context()
    if options.any_certificate:
        context.check_hostname = False
        context.verify_mode = ssl.CERT_NONE

    results = check_all(options.targets, max(1, options.timeout), context)
    now = int(time.time())
    start = first_bar(options.period, now)
    services = [{"target": t, "up": up, "error": error, "ms": None if ms is None else round(ms, 1),
                 "since": None, "checked": None if up is None else now, "uptime": None, "bars": []}
                for t, (up, ms, error) in results.items()]
    history_error = ""
    try:
        db = open_history()
        record(db, results, now)
        for service in services:
            state = db.execute("SELECT since, checked FROM state WHERE target = ?", (service["target"],)).fetchone()
            if state:
                service["since"], service["checked"] = state
            service["bars"] = read_bars(db, service["target"], options.period, start)
            checks = sum(b[0] for b in service["bars"])
            if checks:
                service["uptime"] = sum(b[1] for b in service["bars"]) / checks * 100
    except (OSError, sqlite3.Error):
        history_error = "NO_HISTORY"    # full disk, damaged file...: the results still count

    # Plain ASCII, so the system's text encoding doesn't matter
    sys.stdout.write(json.dumps({"checkedAt": now, "historyError": history_error, "firstBar": start,
                                 "barSeconds": PERIODS[options.period][1], "services": services}) + "\n")
    sys.stdout.flush()
    os._exit(0)


if __name__ == "__main__":
    main()
