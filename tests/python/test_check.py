# SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
# SPDX-License-Identifier: GPL-3.0-or-later

import json
import os
import socket
import ssl
import stat
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

from common import ROOT, Server, load

SCRIPT = "neon-uptime/contents/code/check.py"
check = load(SCRIPT)
CONTEXT = ssl.create_default_context()


class Checks(unittest.TestCase):
    def test_http(self):
        with Server({"/ok": (200, {}, b"x"), "/login": (401, {}, b""), "/forbidden": (403, {}, b""),
                     "/broken": (500, {}, b""), "/moved": (302, {"Location": "/ok"}, b""),
                     "/ftp": (302, {"Location": "ftp://127.0.0.1:1/"}, b"")}) as server:
            for path in ("/ok", "/login", "/forbidden", "/moved"):
                with self.subTest(path):
                    self.assertGreater(check.check(server.url + path, 5, CONTEXT), 0)
            for path, reason in (("/broken", "HTTP_500"), ("/none", "HTTP_404"), ("/ftp", "BAD_REPLY")):
                with self.subTest(path), self.assertRaisesRegex(check.Down, reason):
                    check.check(server.url + path, 5, CONTEXT)
            self.assertGreater(check.check(f"tcp://127.0.0.1:{server.port}", 5, CONTEXT), 0)

    def test_bad_addresses(self):
        for target in ("ping://-f", "tcp://example.org", "ftp://example.org", "http://", "tcp://example.org:99999", "x"):
            with self.subTest(target), self.assertRaisesRegex(check.Unknown, "BAD_ADDRESS"):
                check.check(target, 1, CONTEXT)

    def test_ping(self):
        def reply(code, out="", err=""):
            return mock.patch.object(check.subprocess, "run", return_value=subprocess.CompletedProcess([], code, out, err))
        with reply(0, "64 bytes from 192.0.2.1: icmp_seq=1 ttl=57 time=3.21 ms") as run:
            self.assertEqual(check.check("ping://192.0.2.1", 2, CONTEXT), 3.21)
            self.assertEqual(run.call_args.args[0][-1], "192.0.2.1")
        for code, out, err, kind, reason in (
                (1, "", "", check.Down, "NO_REPLY"), (1, "Destination Host Unreachable", "", check.Down, "UNREACHABLE"),
                (2, "", "ping: x: Name or service not known", check.Down, "HOST_NOT_FOUND"),
                (2, "", "ping: socket: Operation not permitted", check.Unknown, "PING_NOT_ALLOWED")):
            with self.subTest(reason), reply(code, out, err), self.assertRaisesRegex(kind, reason):
                check.check("ping://host", 2, CONTEXT)

    def test_reasons(self):
        for error, reason in ((TimeoutError(), "TIMEOUT"), (ConnectionRefusedError(), "REFUSED"), (OSError(), "UNREACHABLE"),
                              (socket.gaierror(), "HOST_NOT_FOUND"), (ValueError(), "BAD_REPLY"),
                              (check.urllib.error.URLError(ssl.SSLCertVerificationError()), "BAD_CERTIFICATE")):
            self.assertEqual(check.reason_for(error), reason)

    def test_retry(self):
        with mock.patch.object(check, "RETRY_AFTER", 0), mock.patch.object(check, "has_network", return_value=True):
            with mock.patch.object(check, "check", side_effect=[OSError(), 5.0]):
                self.assertEqual(check.check_twice("x", 1, None), (True, 5.0, ""))
            with mock.patch.object(check, "check", side_effect=[OSError(), OSError()]):
                self.assertEqual(check.check_twice("x", 1, None), (False, None, "UNREACHABLE"))
        with mock.patch.object(check, "RETRY_AFTER", 0), mock.patch.object(check, "has_network", return_value=False):
            with mock.patch.object(check, "check", side_effect=OSError()):
                self.assertEqual(check.check_twice("x", 1, None), (None, None, "NO_NETWORK"))


class History(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.state = folder.name
        patch = mock.patch.dict(os.environ, {"XDG_STATE_HOME": folder.name})
        patch.start()
        self.addCleanup(patch.stop)

    def open(self):
        db = check.open_history()
        self.addCleanup(db.close)
        return db

    def test_record(self):
        db, now = self.open(), 1_800_000_000
        for step, result in enumerate([(True, 10.0, ""), (True, 30.0, ""), (False, None, "X"), (None, None, "NO_NETWORK")]):
            check.record(db, {"t": result}, now + step)
        start = check.first_bar("3h", now)
        self.assertEqual(check.read_bars(db, "t", "3h", start)[-1], [3, 2, 20.0])
        self.assertEqual(db.execute("SELECT up, since, checked FROM state").fetchone(), (0, now + 2, now + 2))

    def test_old_history_is_removed(self):
        db, now = self.open(), 1_800_000_000
        check.record(db, {"old": (True, 1.0, "")}, now - check.KEEP - 1000)
        check.record(db, {"new": (True, 1.0, "")}, now)
        self.assertEqual(db.execute("SELECT target FROM slots").fetchall(), [("new",)])
        self.assertEqual(db.execute("SELECT target FROM state").fetchall(), [("new",)])

    def test_periods(self):
        for period, (count, seconds) in check.PERIODS.items():
            now = 1_800_000_123
            start = check.first_bar(period, now)
            self.assertTrue(start + (count - 1) * seconds <= now < start + count * seconds, period)

    def test_only_the_user_can_read_it(self):
        self.open()
        self.assertEqual(stat.S_IMODE(os.stat(os.path.join(self.state, "neon-uptime")).st_mode), 0o700)

    def run_script(self, *args):
        out = subprocess.run([sys.executable, "-I", ROOT / SCRIPT, *args], capture_output=True, text=True, timeout=60)
        return json.loads(out.stdout)

    def test_whole_script(self):
        with Server({"/": (200, {}, b"x")}) as server:
            reply = self.run_script("--period", "24h", "--timeout", "2", "--", server.url + "/", "ping://-f")
        up, bad = reply["services"]
        self.assertEqual((up["up"], up["uptime"], len(up["bars"]), reply["historyError"]), (True, 100.0, 48, ""))
        self.assertEqual((bad["up"], bad["error"], bad["uptime"]), (None, "BAD_ADDRESS", None))

    def test_damaged_history(self):
        os.makedirs(os.path.join(self.state, "neon-uptime"))
        with open(os.path.join(self.state, "neon-uptime", "history.db"), "w") as file:
            file.write("not a database" * 100)
        with Server({"/": (200, {}, b"x")}) as server:
            reply = self.run_script("--", server.url + "/")
        self.assertEqual((reply["services"][0]["up"], reply["historyError"]), (True, "NO_HISTORY"))


if __name__ == "__main__":
    unittest.main()
