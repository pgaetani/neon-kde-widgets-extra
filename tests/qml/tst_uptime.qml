// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtTest
import "../../neon-uptime/contents/ui/uptime.js" as Uptime

TestCase {
    name: "Uptime"

    function test_parseAddress_data() {
        return [
            { tag: "web", text: "https://example.org/a", want: "HTTP https://example.org/a" },
            { tag: "web, capitals", text: "HTTPS://example.org", want: "HTTP https://example.org" },
            { tag: "page without scheme", text: "example.org/a", want: "HTTP http://example.org/a" },
            { tag: "port", text: "example.org:22", want: "TCP tcp://example.org:22" },
            { tag: "port 0", text: "example.org:0", want: null },
            { tag: "port too high", text: "example.org:65536", want: null },
            { tag: "name", text: "example.org", want: "PING ping://example.org" },
            { tag: "IPv4", text: "192.0.2.1", want: "PING ping://192.0.2.1" },
            { tag: "IPv6", text: "2001:db8::1", want: "PING ping://[2001:db8::1]" },
            { tag: "IPv6 with port", text: "[2001:db8::1]:443", want: "TCP tcp://[2001:db8::1]:443" },
            { tag: "option", text: "-f", want: null },
            { tag: "option as host", text: "ping://-f", want: null },
            { tag: "shell", text: "a;reboot", want: null },
            { tag: "password", text: "https://user:pw@example.org", want: null },
            { tag: "script", text: "javascript:alert(1)", want: null },
            { tag: "file", text: "file:///etc/passwd", want: null },
            { tag: "empty", text: "", want: null }
        ];
    }
    function test_parseAddress(d) {
        const a = Uptime.parseAddress(d.text);
        compare(a ? a.kind + " " + a.target : null, d.want);
    }
    function test_parseAll() {
        const list = Uptime.parseAll(["https://www.example.org My site", "https://www.example.org", "???", "example.org:22"]);
        compare(list.map(s => s.name).join(), "My site,example.org:22");
    }
    function test_duration() {
        compare([0, 59, 60, 3599, 3600, 4800, 86400, 100000].map(Uptime.duration).join(), "0S,59S,1M,59M,1H,1H 20M,1D,1D 3H");
        compare(Uptime.duration(-5), "0S");
    }
    function test_percent() {
        compare([100, 99.999, 50, 5.55, 0].map(Uptime.percent).join(), "100%,99.9%,50.0%,5.5%,0.0%");
        compare(Uptime.percent(null), "--%");
    }
    function test_responseTime() {
        compare([null, 0.4, 73.4, 12345].map(Uptime.responseTime).join(), ",<1 MS,73 MS,12.3 S");
    }
    function test_mergeBars() {
        const bars = [[1, 1, 10], [2, 2, 20], [2, 0, null], [4, 4, 40]];
        compare(Uptime.mergeBars(bars, 1), bars);
        const merged = Uptime.mergeBars(bars, 3);         // counted from the newest
        compare(merged.length, 2);
        compare(merged[1][0], 8);
        compare(merged[1][1], 6);
        fuzzyCompare(merged[1][2], (20 * 2 + 40 * 4) / 6, 0.001);
    }
}
