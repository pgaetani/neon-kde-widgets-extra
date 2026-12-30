#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
# SPDX-License-Identifier: GPL-3.0-or-later

"""A stand-in for Pi-hole 6's REST API, for the tests and for screenshots.

    fake_pihole.py [--port N]     prints the port it listens on, then serves until killed

The first part of the path picks how it behaves, so that every test can use one of its own:
http://127.0.0.1:PORT/<scenario>[-<anything>]/api/... with these scenarios:

    ok         the app password is "secret"
    open       no password set
    expired    the first session stops working after the login
    totp       the password is refused, because two-factor login is on
    limited    429 Too Many Requests
    seats      all of the Pi-hole's sessions are taken
    slow       never answers in time
    other      a web server that isn't a Pi-hole

GET /log/<scenario>... returns the requests it got so far: ["POST /auth", ...]
"""

import argparse
import json
import math
import threading
import time
from collections import defaultdict
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PASSWORD = "secret"
requests = defaultdict(list)
sessions = defaultdict(set)
lock = threading.Lock()


def history(now):
    slots = []
    for i in range(144):
        total = int(400 + 300 * math.sin(i / 11) + 90 * math.sin(i / 2.3))
        slots.append({"timestamp": now - now % 600 - (143 - i) * 600 + 300, "total": total,
                      "cached": total // 2, "blocked": total // 9, "forwarded": total // 3})
    return slots


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def reply(self, status, body):
        data = body.encode() if isinstance(body, str) else json.dumps(body).encode()
        self.send_response(status)
        self.send_header("Content-Type", "text/html" if isinstance(body, str) else "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def handle_any(self):
        length = int(self.headers.get("Content-Length") or 0)
        payload = self.rfile.read(length)
        _, place, *rest = self.path.split("/", 2)
        if place == "log":
            with lock:
                self.reply(200, requests[rest[0]])
            return
        path = "/" + "".join(rest).removeprefix("api/")
        scenario = place.split("-")[0]
        with lock:
            requests[place].append(f"{self.command} {path}")
        try:
            self.answer(place, scenario, path, payload)
        except (BrokenPipeError, ConnectionResetError):
            pass

    do_GET = do_POST = do_DELETE = handle_any

    def answer(self, place, scenario, path, payload):
        sid = self.headers.get("X-FTL-SID")
        if scenario == "slow":
            time.sleep(30)
        if scenario == "other":
            self.reply(404, "<html>Not here</html>")
        elif scenario == "limited":
            self.reply(429, {"error": {"key": "rate_limiting"}})
        elif scenario == "seats":
            self.reply(429, {"error": {"key": "api_seats_exceeded"}})
        elif path == "/auth":
            self.auth(place, scenario, sid, payload)
        elif scenario != "open" and sid not in sessions[place]:
            self.reply(401, {"error": {"key": "unauthorized"}})
        else:
            self.data(path)

    def auth(self, place, scenario, sid, payload):
        if self.command == "DELETE":
            sessions[place].discard(sid)
            self.reply(204, {})
        elif scenario == "open":
            self.reply(200, {"session": {"valid": True, "sid": None}})
        elif scenario != "totp" and payload and json.loads(payload).get("password") == PASSWORD:
            with lock:
                count = sum(r == "POST /auth" for r in requests[place])
            new = f"session{count}"
            if scenario != "expired" or count > 1:
                sessions[place].add(new)
            self.reply(200, {"session": {"valid": True, "sid": new}})
        else:
            self.reply(401, {"session": {"valid": False, "totp": scenario == "totp"}})

    def data(self, path):
        now = int(time.time())
        if path == "/stats/summary":
            self.reply(200, {"queries": {"total": 48210, "blocked": 4021, "cached": 29876, "frequency": 5.2},
                             "clients": {"active": 24, "total": 31},
                             "gravity": {"domains_being_blocked": 301535, "last_update": now - 3 * 86400}})
        elif path == "/dns/blocking":
            self.reply(200, {"blocking": "enabled", "timer": None})
        elif path.startswith("/stats/recent_blocked"):
            self.reply(200, {"blocked": ["telemetry.example.com"]})
        elif path == "/history":
            self.reply(200, {"history": history(now)})
        else:
            self.reply(404, {"error": {"key": "not_found"}})


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--port", type=int, default=0)
    server = ThreadingHTTPServer(("127.0.0.1", parser.parse_args().port), Handler)
    print(server.server_address[1], flush=True)
    server.serve_forever()
