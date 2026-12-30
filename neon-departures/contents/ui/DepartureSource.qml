// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import "board.js" as Board

// Departures from Transitous. Each stop has its own request, so one that
// fails doesn't affect the others, and keeps what it had until it works again.
Item {
    id: source

    property var stops: []               // see parseStop in board.js
    property int interval: 60000         // ms

    // Results
    property var boards: ({})            // query -> departures
    property var errors: ({})            // query -> reason the last request failed
    property double updatedAt: 0         // last time any stop was answered (ms)

    readonly property var wanted: stops.map(s => ({ query: Board.query(s), walk: s.walk }))
    readonly property string request: JSON.stringify(wanted)
    property var pending: []
    property int generation: 0           // replies from before a settings change are ignored
    property double nextAt: 0            // when to ask again (ms)

    visible: false

    function poll() {
        abortAll();
        const found = {}, failed = {};
        let left = wanted.length;
        nextAt = Date.now() + interval;
        if (left === 0) {
            boards = {};
            errors = {};
            return;
        }
        watchdog.restart();
        for (const w of wanted) {
            // Start at the first departure that can be reached
            const time = w.walk > 0 ? "&time=" + new Date(Date.now() + (w.walk - 1) * 60000).toISOString() : "";
            get(w.query + time, (status, body) => {
                if (status === 200 && Array.isArray(body?.stopTimes))
                    found[w.query] = Board.parseDepartures(body.stopTimes);
                else
                    failed[w.query] = status === 0 ? "OFFLINE" : status === 429 ? "RATE_LIMITED"
                                    : status === 404 ? "UNKNOWN_STOP" : "ERROR_" + status;
                if (--left === 0)
                    settle(found, failed);
            });
        }
    }

    function settle(found, failed) {
        watchdog.stop();
        const merged = {};
        for (const w of wanted) {
            if (found[w.query] ?? boards[w.query])
                merged[w.query] = found[w.query] ?? boards[w.query];
        }
        boards = merged;
        errors = failed;
        const reasons = Object.values(failed);
        if (Object.keys(found).length > 0)
            updatedAt = Date.now();
        // It's a shared community server: at night, when nothing leaves soon, ask less often
        const soon = Object.values(merged).some(b => b.some(d => d.time > Date.now() && d.time < Date.now() + 1800000));
        nextAt = Date.now() + (reasons.includes("RATE_LIMITED") ? Math.max(interval, 600000)
                             : reasons.length > 0 ? Math.max(interval, 60000)
                             : soon ? interval : Math.max(interval, 300000));
    }

    // done(status, body): status 0 = no answer, body = parsed JSON or null
    function get(path, done) {
        const started = generation;
        const xhr = new XMLHttpRequest();
        pending.push(xhr);
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || started !== source?.generation)
                return;
            source.pending = source.pending.filter(x => x !== xhr);
            let body = null;
            try { body = JSON.parse(xhr.responseText); } catch (e) { /* not JSON */ }
            done(xhr.status, body);
        };
        xhr.open("GET", Board.API + path);
        xhr.setRequestHeader("User-Agent", Board.USER_AGENT);
        xhr.send();
    }

    function abortAll() {
        generation++;                              // before abort(): it reports DONE
        for (const xhr of pending)
            xhr.abort();
        pending = [];
        watchdog.stop();
    }

    // callLater merges settings that change together. It also covers the first start.
    onRequestChanged: Qt.callLater(poll)
    onIntervalChanged: nextAt = Math.min(nextAt, Date.now() + interval)
    Component.onDestruction: abortAll()

    // Checks the clock instead of waiting the whole interval, which would
    // stand still while the computer sleeps
    Timer {
        interval: 5000
        repeat: true
        running: source.wanted.length > 0
        onTriggered: if (Date.now() >= source.nextAt) source.poll()
    }
    Timer {
        id: watchdog
        interval: 20000
        onTriggered: {
            source.abortAll();
            const failed = {};
            for (const w of source.wanted)
                failed[w.query] = "TIMEOUT";
            source.settle({}, failed);
        }
    }
}
