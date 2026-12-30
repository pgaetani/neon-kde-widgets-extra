// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

// Daily reference rates from Frankfurter (https://frankfurter.dev), a free service
// without accounts or keys that blends the rates published by central banks.
// Each pair has its own request, so one unknown currency doesn't affect the others.
Item {
    id: source

    property var pairs: []               // [{ key, base, quote }], see pairs.js
    property int days: 30                // length of the history
    property int interval: 3600000       // ms

    // Results
    property var rates: ({})             // key -> daily rates, oldest first
    property var errors: ({})            // key -> reason the last request failed
    property double updatedAt: 0         // last time everything was answered (ms)

    signal updated()

    readonly property string api: "https://api.frankfurter.dev/v2/rates"
    readonly property string request: pairs.map(p => p.key).join(",") + ";" + days
    property var pending: []
    property int generation: 0           // replies from before a settings change are ignored
    property double nextAt: 0            // when to ask again (ms)

    visible: false

    function poll() {
        abortAll();
        const from = new Date(Date.now() - days * 86400000).toISOString().slice(0, 10);
        const failed = {};
        let left = pairs.length;
        const settle = () => {
            watchdog.stop();
            errors = failed;
            const reasons = Object.values(failed);
            if (reasons.length === 0)
                updatedAt = Date.now();
            // Asking again won't make an unknown currency known
            const wait = reasons.includes("RATE_LIMITED") ? 900000
                       : reasons.some(r => r !== "UNKNOWN") ? 60000 : interval;
            nextAt = Date.now() + wait;
            updated();
        };
        nextAt = Date.now() + interval;
        if (left === 0) {
            settle();
            return;
        }
        watchdog.restart();
        for (const pair of pairs) {
            get(api + "?base=" + pair.base + "&quotes=" + pair.quote + "&from=" + from, (status, body) => {
                const series = Array.isArray(body) ? body.map(r => r.rate).filter(r => r > 0) : [];
                if (status === 200 && series.length > 0)
                    rates = Object.assign({}, rates, { [pair.key]: series });
                else
                    failed[pair.key] = status === 0 ? "OFFLINE" : status === 429 ? "RATE_LIMITED"
                                     : status === 422 || status === 404 || status === 200 ? "UNKNOWN" : "ERROR_" + status;
                if (--left === 0)
                    settle();
            });
        }
    }

    // done(status, body): status 0 = no answer, body = parsed JSON or null
    function get(url, done) {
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
        xhr.open("GET", url);
        xhr.send();
    }

    function abortAll() {
        generation++;                              // before abort(): it reports DONE
        for (const xhr of pending)
            xhr.abort();
        pending = [];
    }

    function restart() {
        rates = {};
        errors = {};
        updatedAt = 0;
        updated();
        poll();
    }

    // callLater merges settings that change together. It also covers the first start.
    onRequestChanged: Qt.callLater(restart)
    onIntervalChanged: nextAt = Math.min(nextAt, Date.now() + interval)
    Component.onDestruction: abortAll()

    // Checks the clock instead of waiting the whole interval, which would
    // stand still while the computer sleeps
    Timer {
        interval: 15000
        repeat: true
        running: true
        onTriggered: if (Date.now() >= source.nextAt) source.poll()
    }
    Timer {
        id: watchdog
        interval: 20000
        onTriggered: {
            source.abortAll();
            const failed = {};
            for (const p of source.pairs)
                failed[p.key] = "TIMEOUT";
            source.errors = failed;
            source.nextAt = Date.now() + 60000;
            source.updated();
        }
    }
}
