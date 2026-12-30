// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import "stocks.js" as Stocks

// Prices and their history from Yahoo Finance. Each symbol has its own request,
// so one unknown symbol doesn't affect the others.
Item {
    id: source

    property var symbols: []
    property string range: "ytd"         // a key of Stocks.RANGES
    property int interval: 120000        // ms, while a market is open

    // Results
    property var quotes: ({})            // symbol -> see Stocks.readChart
    property var errors: ({})            // symbol -> reason the last request failed
    property bool marketOpen: false      // at least one of the symbols is being traded

    signal updated()

    readonly property int closedInterval: Math.max(interval, 900000)
    // Sorted, so changing only the order doesn't start over
    readonly property string request: symbols.slice().sort().join(",") + ";" + range
    property var pending: ({})           // symbol -> its unanswered request
    property var failed: ({})            // errors of the update in progress
    property int generation: 0           // replies from before a settings change are ignored
    property double nextAt: 0            // when to ask again (ms)

    visible: false

    function poll() {
        abortAll();
        failed = {};
        nextAt = Date.now() + interval;
        if (symbols.length === 0) {
            settle();
            return;
        }
        watchdog.restart();
        const range = Stocks.rangeOf(source.range);
        const started = generation;
        const requests = {};
        for (const symbol of symbols)
            requests[symbol] = new XMLHttpRequest();
        pending = requests;
        for (const symbol of symbols) {
            const xhr = requests[symbol];
            xhr.onreadystatechange = () => {
                if (xhr.readyState !== XMLHttpRequest.DONE || started !== source?.generation)
                    return;
                let quote = null;
                try { quote = Stocks.readChart(JSON.parse(xhr.responseText)); } catch (e) { /* not JSON */ }
                if (xhr.status === 200 && quote)
                    source.quotes = Object.assign({}, source.quotes, { [symbol]: quote });
                else
                    source.failed[symbol] = xhr.status === 0 ? "OFFLINE" : xhr.status === 429 ? "RATE_LIMITED"
                                          : xhr.status === 404 || xhr.status === 200 ? "UNKNOWN" : "ERROR_" + xhr.status;
                delete source.pending[symbol];
                if (Object.keys(source.pending).length === 0)
                    source.settle();
            };
            xhr.open("GET", Stocks.API + "v8/finance/chart/" + encodeURIComponent(symbol)
                            + "?range=" + range.key + "&interval=" + Stocks.stepOf(range, new Date()));
            xhr.setRequestHeader("User-Agent", Stocks.USER_AGENT);
            xhr.send();
        }
    }

    // Everything is answered or given up on
    function settle() {
        watchdog.stop();
        errors = failed;
        checkMarket();
        const reasons = Object.values(errors);
        // Asking again won't make an unknown symbol known
        const wait = reasons.includes("RATE_LIMITED") ? 900000
                   : reasons.some(r => r !== "UNKNOWN") ? 60000
                   : marketOpen ? interval : closedInterval;
        // Don't sleep through an opening that's already announced
        const now = Date.now();
        const openings = reasons.includes("RATE_LIMITED") ? []
                       : Object.values(quotes).map(q => q.opens).filter(t => t > now);
        nextAt = Math.min(now + wait, ...openings);
        updated();
    }

    function checkMarket() {
        const now = Date.now();
        marketOpen = Object.values(quotes).some(q => now >= q.opens && now < q.closes);
    }

    function abortAll() {
        generation++;                              // before abort(): it reports DONE
        for (const xhr of Object.values(pending))
            xhr.abort();
        pending = {};
    }

    function restart() {
        quotes = {};
        errors = {};
        marketOpen = false;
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
        onTriggered: {
            source.checkMarket();
            if (Date.now() >= source.nextAt)
                source.poll();
        }
    }
    Timer {
        id: watchdog
        interval: 20000
        onTriggered: {
            for (const symbol of Object.keys(source.pending))
                source.failed[symbol] = "TIMEOUT";
            source.abortAll();
            source.settle();
        }
    }
}
