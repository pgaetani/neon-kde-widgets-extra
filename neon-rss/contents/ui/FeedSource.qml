// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import "playlist.js" as Playlist

// Headlines of all feeds. Downloading and parsing happen in a separate process
// (code/fetch.py) at low priority, so Plasma never waits for a server or works
// through a feed's XML: all that arrives here is a short list. `timeout` ends the
// process if it ever hangs.
Item {
    id: source

    property var feedLines: []           // "url name", from the settings
    property int perFeed: 15             // headlines to keep of each feed
    property int interval: 900000        // ms

    // [{ url, name, error, items: [{ title, link, time, source }] }], in the order of the settings
    property var feeds: []
    property double updatedAt: 0         // last time any feed answered (ms)
    property string problem: ""          // reason for the NO SIGNAL screen, "" = fine

    readonly property int count: feeds.reduce((sum, f) => sum + f.items.length, 0)
    readonly property int working: feeds.filter(f => !f.error).length

    // As text, so that applying settings without changes here doesn't fetch again
    readonly property string wantedText: {
        const seen = new Set();
        return JSON.stringify(Array.from(feedLines ?? []).map(Playlist.parseFeed)
                                   .filter(f => f.url && !seen.has(f.url) && seen.add(f.url)));
    }
    readonly property var wanted: JSON.parse(wantedText)
    readonly property string script: decodeURIComponent(String(Qt.resolvedUrl("../code/fetch.py")).replace(/^file:\/\//, ""))

    visible: false

    function refresh() { fetcher.run(); }

    // Names come from the settings, else from the feed, else from the address
    function nameOf(feed, title) {
        return feed.name || title || feed.url.replace(/^\w+:\/\/(www\.)?/, "").replace(/\/.*/, "");
    }

    function receive(stdout, exitCode) {
        let replies = null;
        try { replies = JSON.parse(stdout); } catch (e) { /* the process failed */ }
        const crashed = replies ? "" : exitCode === 124 || exitCode === 137 ? "TIMEOUT"
                                     : exitCode === 127 ? "PYTHON_3_MISSING" : "FETCH_FAILED";
        // A feed that fails keeps the headlines it had
        const old = feeds;
        const next = wanted.map(w => {
            const reply = replies?.find(r => r.url === w.url);
            const before = old.find(f => f.url === w.url);
            const error = crashed || (reply?.error ?? "FETCH_FAILED");
            const title = reply?.title || before?.title || "";
            const name = nameOf(w, title);
            const items = error ? before?.items ?? [] : reply.items;
            return { url: w.url, title: title, name: name, error: error,
                     items: items.map(i => ({ title: i.title, link: i.link, time: i.time, source: name })) };
        });
        if (next.some(f => !f.error))
            updatedAt = Date.now();
        else
            retry.restart();
        // Same headlines as before: leave the ticker alone
        if (JSON.stringify(next) !== JSON.stringify(old))
            feeds = next;
        const errors = [...new Set(next.map(f => f.error))];
        problem = count > 0 ? "" : errors.length === 1 ? errors[0] : "NO_FEED_WORKS";
    }

    onWantedChanged: {
        retry.stop();
        // Drop removed feeds and apply new names right away
        feeds = wanted.map(w => {
            const f = (feeds ?? []).find(o => o.url === w.url);
            if (!f)
                return null;
            const name = nameOf(w, f.title);
            return Object.assign({}, f, { name: name, items: f.items.map(i => Object.assign({}, i, { source: name })) });
        }).filter(f => f);
        problem = "";
    }

    CommandSource {
        id: fetcher
        interval: source.interval
        active: source.wanted.length > 0
        // Reruns by itself when the command changes
        command: ["timeout", "-k", "2", "25", "nice", "-n", "10", "python3", "-I", source.script, source.perFeed]
                    .concat(source.wanted.map(f => f.url)).map(quote).join(" ")
        onFinished: (stdout, exitCode) => source.receive(stdout, exitCode)
    }

    // Nothing worked, e.g. the network isn't up yet after logging in: don't wait
    // for the next regular update
    Timer {
        id: retry
        interval: Math.min(60000, source.interval)
        onTriggered: source.refresh()
    }
}
