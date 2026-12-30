// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtTest
import NeonTest
import "../../neon-pihole/contents/ui"

Item {
    id: root

    Component {
        id: maker
        PiholeSource { interval: 100000 }
    }
    SignalSpy { id: updated; signalName: "updated" }

    TestCase {
        name: "PiholeSource"
        property int run: 0
        property var source: null

        function start(scenario, password) {
            const address = Env.pihole + "/" + scenario + "-" + (++run);
            source = createTemporaryObject(maker, root, { address: address, password: password });
            updated.target = source;
            updated.clear();
            updated.wait(5000);
            return address;
        }
        // The requests the server got, once there are `count`
        function log(address, count) {
            let list = [];
            tryVerify(() => {
                const xhr = new XMLHttpRequest();
                xhr.open("GET", address.replace(Env.pihole, Env.pihole + "/log"), false);
                xhr.send();
                list = JSON.parse(xhr.responseText);
                return list.length >= count;
            }, 3000);
            return list;
        }

        function test_login() {
            start("ok", "secret");
            compare(source.problem, "");
            compare(source.stats.queries.total, 48210);
            compare(source.blocking.blocking, "enabled");
            compare(source.lastBlocked, "telemetry.example.com");
            compare(source.history.length, 144);
        }
        function test_oneSessionIsReused() {
            const address = start("ok", "secret");
            source.poll();
            updated.wait(5000);
            compare(log(address, 6).filter(r => r.endsWith("/auth")).length, 1);
        }
        function test_withoutPassword() {
            start("open", "");
            compare(source.problem, "");
            verify(source.stats);
        }
        function test_problems_data() {
            return [{ tag: "PASSWORD_NEEDED", scenario: "ok", password: "" }, { tag: "WRONG_PASSWORD", scenario: "ok", password: "x" },
                    { tag: "APP_PASSWORD_NEEDED", scenario: "totp", password: "x" }, { tag: "RATE_LIMITED", scenario: "limited", password: "x" },
                    { tag: "TOO_MANY_SESSIONS", scenario: "seats", password: "x" }, { tag: "NOT_PIHOLE_V6", scenario: "other", password: "x" }];
        }
        function test_problems(d) {
            start(d.scenario, d.password);
            compare(source.problem, d.tag);
            compare(source.stats, null);
        }
        // Pi-hole blocks clients that keep trying
        function test_wrongPasswordIsNotRepeated() {
            const address = start("ok", "x");
            for (let i = 0; i < 5; i++)
                source.poll();
            wait(200);
            compare(log(address, 1).length, 1);
        }
        function test_expiredSession() {
            const address = start("expired", "secret");
            // The first session fails right after the login: it may only ask for one more
            source.poll();
            updated.wait(5000);
            compare(source.problem, "");
            verify(log(address, 1).filter(r => r === "POST /auth").length <= 2);
        }
        function test_offline() {
            source = createTemporaryObject(maker, root, { address: "http://127.0.0.1:1", password: "" });
            updated.target = source;
            updated.clear();
            updated.wait(5000);
            compare(source.problem, "OFFLINE");
        }
        function test_noAnswer() {
            const address = Env.pihole + "/slow-" + (++run);
            source = createTemporaryObject(maker, root, { address: address, password: "" });
            updated.target = source;
            updated.clear();
            updated.wait(12000);
            compare(source.problem, "TIMEOUT");
            verify(!source.busy);
        }
        function test_logsOut() {
            const address = start("ok", "secret");
            source.destroy();
            tryVerify(() => log(address, 1).includes("DELETE /auth"), 3000);
        }
        function test_addresses_data() {
            return [{ tag: "name", text: "pi.hole", want: "http://pi.hole/api" }, { tag: "admin page", text: "https://dns.example:8443/admin/", want: "https://dns.example:8443/api" },
                    { tag: "API", text: " http://pi.hole/api ", want: "http://pi.hole/api" }, { tag: "empty", text: "", want: "" }];
        }
        function test_addresses(d) {
            const s = createTemporaryObject(maker, null, { address: d.text });
            compare(s.api, d.want);
        }
    }
}
