// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtTest
import "../../shared/ui"
import "../../shared/ui/order.js" as Order
import "../../shared/ui/fit.js" as Fit

Root {
    width: 800; height: 800

    Beat { id: beat; every: 100 }
    TestCase {
        name: "Beat"
        function test_untilNext_data() {
            return [
                { tag: "on time", now: 5000, want: 100 },
                { tag: "a little late", now: 5010, want: 90 },
                { tag: "very late", now: 5060, want: 40 },
                { tag: "a little early", now: 4990, want: 110 }     // not twice for the same beat
            ];
        }
        function test_untilNext(d) { compare(beat.untilNext(d.now), d.want); }

        SignalSpy { id: beats; target: beat; signalName: "triggered" }
        function test_rate() {
            beat.start();
            wait(1050);
            beat.stop();
            verify(beats.count >= 8 && beats.count <= 11, beats.count);
        }
    }

    FakeHost { id: sweeping; sweepEnabled: true }
    NeonFrame { id: frame; host: sweeping; width: 100; height: 100 }
    TestCase {
        name: "NeonFrame"
        when: windowShown
        function sweep() { return Array.from(frame.data).find(o => o instanceof Beat); }
        function test_restsWhenHidden() {
            verify(sweep().running);
            sweeping.fullShown = false;             // the popup of a panel is closed
            verify(!sweep().running);
            sweeping.fullShown = true;
            sweeping.sweepEnabled = false;
            verify(!sweep().running);
        }
    }

    TestCase {
        name: "Order"
        function test_merge_data() {
            return [
                { tag: "nothing saved", saved: "", want: "a,b,c" },
                { tag: "undefined", saved: undefined, want: "a,b,c" },
                { tag: "saved order", saved: "c,a,b", want: "c,a,b" },
                { tag: "unknown keys are dropped", saved: "x,c,b,a,y", want: "c,b,a" },
                { tag: "duplicates are dropped", saved: "b,b,a,c", want: "b,a,c" },
                { tag: "new metric goes after its neighbor", saved: "c,a", want: "c,a,b" },
                { tag: "new first metric goes first", saved: "c,b", want: "a,c,b" }
            ];
        }
        function test_merge(d) { compare(Order.merge(d.saved, ["a", "b", "c"]).join(","), d.want); }
    }

    TestCase {
        name: "Fit"
        function test_best() {
            compare(Fit.best([[1.2]]).scale, 1);
            compare(Fit.best([[0.9, 2]]).level, 0);           // hardly smaller: keep the long version
            compare(Fit.best([[0.5, 2], [2, 2]]).level, 1);   // one row too narrow: all take the shorter one
            compare(Fit.best([[0.1, 0.2]]).scale, Fit.MIN_SCALE);
            compare(Fit.best([[0.1], [2, 3, 4]]).level, 2);   // rows without shorter versions
        }
    }

    CommandSource { id: command; interval: 100000; active: true }
    SignalSpy { id: finished; target: command; signalName: "finished" }
    TestCase {
        name: "CommandSource"
        function init() { command.command = ""; finished.clear(); }

        // What a shell makes of a quoted text has to be that text again
        function test_quote_data() {
            return [{ tag: "plain", text: "abc" }, { tag: "quote", text: "it's" }, { tag: "only quotes", text: "'''" },
                    { tag: "substitution", text: "$(echo no) `echo no` $HOME" }, { tag: "operators", text: "a; b && c | d > e #f" },
                    { tag: "backslash", text: "\\'\\n\\" }, { tag: "lines", text: "a\nb" }, { tag: "empty", text: "" },
                    { tag: "breaking out", text: "'; echo no; '" }];
        }
        function test_quote(d) {
            command.command = "printf '%s' " + command.quote(d.text);
            finished.wait(5000);
            compare(finished.signalArguments[0][0], d.text);
            compare(finished.signalArguments[0][1], 0);
        }
        function test_exitCode() {
            command.command = "echo problem >&2; exit 3";
            finished.wait(5000);
            compare(finished.signalArguments[0][1], 3);
            compare(finished.signalArguments[0][2].trim(), "problem");
        }
        function test_outdatedCommandIsIgnored() {
            command.command = "sleep 0.3; echo old";
            command.command = "echo new";
            wait(600);
            compare(finished.count, 1);
            compare(finished.signalArguments[0][0].trim(), "new");
        }
    }

    // ---- the layout of a list of metrics ----
    FakeHost { id: host }
    NeonMetricView { id: view; host: host; width: 400; height: 400 }
    TestCase {
        name: "MetricView"
        when: windowShown

        function init() {
            host.metricInfo = ["a", "b", "c", "d"].map(k => ({ key: k, label: "TST." + k, short: k, chars: 5 }));
            host.graphed = {};
            view.width = 400; view.height = 400;
        }
        function shownKeys() { return view.plan.columns.map(c => c.join("")).join("|"); }

        function test_views_data() {
            const gu = view.gu;
            return [
                { tag: "roomy", w: gu * 22, h: gu * 30, mode: "full", cols: 1 },
                { tag: "wide", w: gu * 60, h: gu * 11, mode: "full", cols: 2 },
                { tag: "low", w: gu * 18, h: gu * 11, mode: "dense", cols: 1 },
                { tag: "tiny", w: gu * 8, h: gu * 4, mode: "tiny" }
            ];
        }
        function test_views(d) {
            view.width = d.w; view.height = d.h;
            compare(view.mode, d.mode);
            if (d.cols)
                compare(view.plan.columns.length, d.cols);
            compare(shownKeys().replace(/\|/g, ""), "abcd");      // no metric is ever dropped
        }
        function test_everySizeFits() {
            host.graphed = { a: true, c: true };
            for (let w = 20; w < 1200; w += 60) {
                for (let h = 20; h < 900; h += 60) {
                    view.width = w; view.height = h;
                    verify(view.u >= 3 && isFinite(view.u), w + "x" + h);
                    compare(shownKeys().replace(/\|/g, ""), "abcd");
                }
            }
        }
        function test_graphsGoFirstWhenItGetsTight() {
            host.graphed = { a: true, b: true, c: true, d: true };
            view.width = view.gu * 22; view.height = view.gu * 60;
            compare(view.mode, "graphs");
            compare(view.plan.graphKeys.length, 4);
            view.height = view.gu * 18;
            compare(view.mode, "graphs");
            verify(view.plan.graphKeys.length < 4);
        }
        function test_nothingSelected() {
            host.metricInfo = [];
            compare(view.plan.columns.length, 0);
            verify(view.u > 0);
        }
        function test_bestSplit_data() {
            return [{ tag: "one column", h: [1, 2, 3], cols: 1, bounds: "0,3", tallest: 6 },
                    { tag: "two", h: [1, 1, 1, 3], cols: 2, bounds: "0,3,4", tallest: 3 },
                    { tag: "three", h: [2, 2, 2], cols: 3, bounds: "0,1,2,3", tallest: 2 }];
        }
        function test_bestSplit(d) {
            const best = view.bestSplit(d.h, d.cols);
            compare(best.bounds.join(","), d.bounds);
            compare(best.tallest, d.tallest);
        }
    }

    NeonNoSignal {
        id: message
        host: FakeHost { offlineText: "A_VERY_LONG_REASON_THAT_NEEDS_MORE_ROOM_THAN_THERE_IS" }
        width: 200; height: 200
        function i18n(text) { return "KEIN EINZIGES SIGNAL"; }
    }
    TestCase {
        name: "NeonNoSignal"
        when: windowShown
        function test_fits() {
            for (const text of message.children[0].children)
                verify(text.contentWidth <= message.width, text.text);
        }
    }

    SegmentBar { id: bar; width: 200; height: 10; u: 10 }
    CompactStat { id: stat; label: "FIN.STOCKS"; valueText: "NO SIGNAL"; pixelSize: 20 }
    TestCase {
        name: "CompactStat"
        when: windowShown
        function test_room() {
            stat.room = Infinity;
            compare(stat.size, 20);
            verify(stat.width > 100);
            stat.room = 80;
            verify(stat.size < 20);
            tryVerify(() => stat.width <= 80, 1000);
        }
        function test_stacked() {
            stat.room = Infinity;
            verify(!stat.stacked);
            const height = stat.height;
            stat.room = stat.oneLine * 0.9;     // a little smaller is fine
            verify(!stat.stacked);
            stat.room = stat.oneLine * 0.6;
            verify(stat.stacked);
            verify(stat.size > 20 * 0.6);
            verify(stat.height > height);
            verify(stat.width <= stat.room);
        }
    }

    TestCase {
        name: "SegmentBar"
        function test_lit() {
            bar.fraction = NaN; compare(bar.lit, 0);
            bar.fraction = 0;   compare(bar.lit, 0);
            bar.fraction = 1;   compare(bar.lit, bar.count);
            bar.fraction = 7;   compare(bar.lit, bar.count);
            bar.fraction = -1;  compare(bar.lit, 0);
        }
        function test_segmentsFillTheWidth() {
            for (let w = 60; w < 500; w += 7) {
                bar.width = w;
                compare(bar.segX(bar.count) - bar.gap, bar.pxW);
            }
        }
    }
}
