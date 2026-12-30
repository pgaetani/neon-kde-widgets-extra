// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtTest
import "../../build/neon-rss/contents/ui"
import "../../build/neon-rss/contents/ui/playlist.js" as Playlist

Root {
    width: 600; height: 200
    function items(name, times) { return times.map(t => ({ title: name + t, link: "https://example.org/" + name + t, time: t, source: name })); }
    readonly property var feeds: [{ items: items("a", [30, 10]) }, { items: items("b", [40, 20, 5]) }]

    TestCase {
        name: "Playlist"
        function order(o) { return Playlist.arrange(feeds, o).map(i => i.title).join(); }
        function test_arrange() {
            compare(order(Playlist.ALTERNATE), "a30,b40,a10,b20,b5");
            compare(order(Playlist.BY_SOURCE), "a30,a10,b40,b20,b5");
            compare(order(Playlist.NEWEST), "b40,a30,b20,a10,b5");
            compare(order(Playlist.RANDOM).split(",").sort().join(), "a10,a30,b20,b40,b5");
            compare(Playlist.arrange([], Playlist.ALTERNATE).length, 0);
        }
        function test_duplicatesAreShownOnce() {
            compare(Playlist.arrange([feeds[0], feeds[0]], Playlist.NEWEST).length, 2);
        }
        function test_parseFeed() {
            const f = Playlist.parseFeed(" https://example.org/feed  My  feed ");
            compare(f.url, "https://example.org/feed");
            compare(f.name, "My  feed");
        }
        function test_age() {
            const now = 1000000000000;
            compare([0, 1e9 - 10, 1e9 - 120, 1e9 - 7200, 1e9 - 3 * 86400, 1e9 + 50].map(t => Playlist.age(t, now)).join(), ",<1M,2M,2H,3D,<1M");
        }
    }

    FakeHost { id: host }
    QtObject {
        id: ticker
        property int order: Playlist.BY_SOURCE
        property int motion: 0
        property int speed: 5
        property int dwell: 1
        property bool smooth: false
        property bool pauseOnHover: true
        property bool showSource: true
        property bool showAge: true
        property double now: Date.now()
        function open(link) {}
    }
    TickerStrip { id: strip; host: host; ticker: ticker; width: 300; height: 40; active: true }
    TestCase {
        name: "TickerStrip"
        function test_everyHeadlineOncePerRound() {
            strip.active = false;                           // only this test moves it
            for (const order of [Playlist.RANDOM, Playlist.ALTERNATE, Playlist.BY_SOURCE, Playlist.NEWEST]) {
                ticker.order = order;
                strip.feeds = [];
                strip.feeds = feeds;
                for (let round = 0; round < 3; round++) {
                    const seen = [];
                    for (let i = 0; i < 5; i++)
                        seen.push(strip.next().title);
                    compare(seen.sort().join(), "a10,a30,b20,b40,b5");
                }
            }
        }
    }
}
