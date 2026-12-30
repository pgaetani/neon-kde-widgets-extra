// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import "standings.js" as Standings

// One competition's table from ESPN. Keeps the last one while requests fail.
Item {
    id: source

    property string league: ""
    property int interval: 600000        // ms

    // Results
    property var table: null             // see Standings.parse
    property string error: ""            // reason the last request failed
    property double updatedAt: 0         // ms

    property var pending: null
    property double nextAt: 0            // when to ask again (ms)

    visible: false

    function poll() {
        abort();
        nextAt = Date.now() + interval;
        watchdog.restart();
        const xhr = new XMLHttpRequest();
        pending = xhr;
        xhr.onreadystatechange = () => {
            // Not the current request anymore: from before a settings change, or given up on
            if (xhr.readyState !== XMLHttpRequest.DONE || xhr !== source?.pending)
                return;
            const table = xhr.status === 200 ? Standings.parse(xhr.responseText) : null;
            source.settle(table, Standings.problemOf(xhr.status, table));
        };
        xhr.open("GET", Standings.address(league));
        xhr.setRequestHeader("User-Agent", Standings.USER_AGENT);
        xhr.send();
    }

    function settle(found, problem) {
        watchdog.stop();
        pending = null;
        error = problem;
        if (found) {
            table = found;
            updatedAt = Date.now();
        }
        const temporary = problem !== "" && !["RATE_LIMITED", "UNKNOWN_LEAGUE", "NO_TABLE"].includes(problem);
        nextAt = Date.now() + (problem === "" ? interval : temporary ? 60000 : Math.max(interval, 900000));
    }

    function abort() {
        const xhr = pending;
        pending = null;                            // before abort(): it reports DONE
        xhr?.abort();
        watchdog.stop();
    }

    function restart() {
        table = null;
        error = "";
        poll();
    }

    // callLater also covers the first start
    onLeagueChanged: Qt.callLater(restart)
    onIntervalChanged: nextAt = Math.min(nextAt, Date.now() + interval)
    Component.onDestruction: abort()

    // Checks the clock instead of waiting the whole interval, which would
    // stand still while the computer sleeps
    Timer {
        interval: 15000
        repeat: true
        running: true
        onTriggered: if (source.nextAt > 0 && Date.now() >= source.nextAt) source.poll()
    }
    Timer {
        id: watchdog
        interval: 20000
        onTriggered: {
            source.abort();
            source.settle(null, "TIMEOUT");
        }
    }
}
