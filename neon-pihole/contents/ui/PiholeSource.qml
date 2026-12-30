// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

// Polls a Pi-hole v6 over its REST API (documented at http://pi.hole/api/docs).
// Pi-hole allows few parallel sessions, so one login is kept and reused.
Item {
    id: source

    property string address              // "pi.hole", "https://dns.example:8443"...
    property string password             // empty if the Pi-hole has none
    property int interval: 5000          // ms
    property bool wantLastBlocked: true
    property bool wantHistory: true

    // Results; null / "" while there's no data
    property var stats: null             // reply of /stats/summary
    property var blocking: null          // reply of /dns/blocking
    property string lastBlocked: ""
    property var history: []             // slots of /history: { timestamp, total, blocked, ... }
    property double historyAt: 0         // when it was fetched (ms)
    property string problem: ""          // reason for the NO SIGNAL screen, "" = fine

    signal updated()

    readonly property string api: {
        let a = address.trim().replace(/\/+$/, "").replace(/\/(admin|api)$/, "");
        if (a && !/^https?:\/\//i.test(a))
            a = "http://" + a;
        return a ? a + "/api" : "";
    }

    property string sid: ""
    property bool loggedIn: false
    property string sessionApi: ""       // where sid belongs, for logging out
    property bool busy: false
    property int generation: 0           // replies from before a settings change are ignored
    property double retryAt: 0           // no requests before this time (ms)
    property var pending: []

    visible: false

    // done(status, body): status 0 = no answer, body = parsed JSON or null
    function request(method, path, payload, done) {
        const started = generation;
        const xhr = new XMLHttpRequest();
        pending.push(xhr);
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || started !== source?.generation)
                return;
            pending = pending.filter(x => x !== xhr);
            let body = null;
            try { body = JSON.parse(xhr.responseText); } catch (e) { /* not JSON */ }
            done(xhr.status, body);
        };
        xhr.open(method, api + path);
        if (sid)
            xhr.setRequestHeader("X-FTL-SID", sid);
        if (payload)
            xhr.setRequestHeader("Content-Type", "application/json");
        xhr.send(payload ? JSON.stringify(payload) : undefined);
    }

    function poll() {
        if (busy || Date.now() < retryAt)
            return;
        if (!api) {
            fail("NO_ADDRESS", 0);
            return;
        }
        busy = true;
        watchdog.restart();
        if (loggedIn)
            fetchStats(true);
        else
            login();
    }

    function login() {
        const reply = (status, body) => {
            if (body?.session?.valid) {
                sid = body.session.sid || "";      // none if the Pi-hole has no password
                sessionApi = api;
                loggedIn = true;
                fetchStats(false);
            } else if (status === 401) {
                // Repeated wrong logins get rate limited, so don't hammer it
                if (!password)
                    fail("PASSWORD_NEEDED", 60000);
                else
                    fail(body?.session?.totp ? "APP_PASSWORD_NEEDED" : "WRONG_PASSWORD", 300000);
            } else {
                failFor(status, body);
            }
        };
        if (password)
            request("POST", "/auth", { password: password }, reply);
        else
            request("GET", "/auth", null, reply);
    }

    function fetchStats(mayLogin) {
        request("GET", "/stats/summary", null, (status, body) => {
            if (status === 401 && mayLogin) {      // session expired
                sid = "";
                loggedIn = false;
                login();
            } else if (status === 200 && body?.queries) {
                stats = body;
                fetchStatus();
            } else {
                failFor(status, body);
            }
        });
    }

    // The extras: if one fails, the statistics are still shown
    function fetchStatus() {
        request("GET", "/dns/blocking", null, (status, body) => {
            blocking = status === 200 ? body : null;
            fetchLastBlocked();
        });
    }
    function fetchLastBlocked() {
        if (!wantLastBlocked) {
            lastBlocked = "";
            fetchHistory();
            return;
        }
        request("GET", "/stats/recent_blocked?count=1", null, (status, body) => {
            lastBlocked = status === 200 ? String(body?.blocked?.[0] ?? "") : "";
            fetchHistory();
        });
    }
    // Only gets a new slot every 10 minutes, so there's no need to ask every time
    function fetchHistory() {
        if (!wantHistory || Date.now() - historyAt < 120000) {
            finish();
            return;
        }
        request("GET", "/history", null, (status, body) => {
            historyAt = Date.now();
            if (status === 200 && Array.isArray(body?.history))
                history = body.history;
            finish();
        });
    }

    function finish() {
        watchdog.stop();
        busy = false;
        problem = "";
        updated();
    }

    function failFor(status, body) {
        if (body?.error?.key === "api_seats_exceeded")
            fail("TOO_MANY_SESSIONS", 60000);
        else if (status === 429)
            fail("RATE_LIMITED", 60000);
        else if (status === 0)
            fail("OFFLINE", 0);
        else if (status === 404 || !body)
            fail("NOT_PIHOLE_V6", 0);
        else
            fail("ERROR_" + status, 0);
    }

    function fail(text, waitMs) {
        watchdog.stop();
        busy = false;
        retryAt = Date.now() + waitMs;
        stats = null;
        blocking = null;
        lastBlocked = "";
        history = [];
        historyAt = 0;
        problem = text;
        updated();
    }

    function abortAll() {
        generation++;                              // before abort(): it reports DONE
        for (const xhr of pending)
            xhr.abort();
        pending = [];
        busy = false;
    }

    // Give the session back instead of leaving it to time out
    function logout() {
        if (sid) {
            const xhr = new XMLHttpRequest();
            xhr.open("DELETE", sessionApi + "/auth");
            xhr.setRequestHeader("X-FTL-SID", sid);
            xhr.send();
        }
        sid = "";
        loggedIn = false;
    }

    function reconnect() {
        abortAll();
        logout();
        history = [];
        historyAt = 0;
        retryAt = 0;
        poll();
    }

    // Address and password change one after the other when settings are applied,
    // so callLater merges them into one login. It also covers the first start.
    onApiChanged: Qt.callLater(reconnect)
    onPasswordChanged: Qt.callLater(reconnect)
    Component.onDestruction: { abortAll(); logout(); }

    Timer {
        interval: source.interval
        repeat: true
        running: true
        onTriggered: source.poll()
    }
    Timer {
        id: watchdog
        interval: 10000
        onTriggered: {
            source.abortAll();
            source.fail("TIMEOUT", 0);
        }
    }
}
