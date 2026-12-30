// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtTest
import "../../neon-pihole/contents/ui"

Root {
    id: root

    Component { id: fakeWallet; FakeWallet {} }
    Component {
        id: configuration
        QtObject {
            property string address: "http://one"
            property string password: ""
            property bool passwordInSettings: false
            property int passwordSaved: 0
        }
    }
    Component { id: login; PiholeLogin {} }

    TestCase {
        name: "PiholeLogin"

        property var wallet
        property var cfg
        function start(settings, state) {
            wallet = createTemporaryObject(fakeWallet, root, state ?? {});
            cfg = createTemporaryObject(configuration, root, settings);
            const made = createTemporaryObject(login, root, { cfg: cfg });
            made.store.wallet = wallet;
            return made;
        }

        function test_no_password() {
            const l = start({});
            tryCompare(l, "ready", true);
            compare(l.password, "");
            compare(wallet.calls, []);           // nobody should be asked to unlock KWallet for nothing
        }
        function test_from_wallet() {
            const l = start({ passwordSaved: 5 }, { entries: { "http://one/api": "secret" } });
            verify(!l.ready);
            tryCompare(l, "ready", true);
            compare(l.password, "secret");
            tryVerify(() => wallet.calls.includes("close"));
        }
        function test_in_settings() {
            const l = start({ password: "plain", passwordInSettings: true });
            tryCompare(l, "ready", true);
            compare(l.password, "plain");
            wait(50);
            compare(cfg.password, "plain");
            compare(wallet.calls, []);
        }
        function test_moved_to_wallet() {
            const l = start({ password: "old" });
            tryCompare(l, "ready", true);
            tryCompare(cfg, "password", "");
            compare(wallet.entries["http://one/api"], "old");
            verify(cfg.passwordSaved > 0);
            wait(50);
            compare(l.password, "old");
        }
        function test_not_moved_data() {
            return [{ tag: "refused", wallet: { allows: false } }, { tag: "disabled", wallet: { enabled: false } },
                    { tag: "not kept", wallet: { keeps: false } }];
        }
        function test_not_moved(data) {
            const l = start({ password: "old" }, data.wallet);
            tryCompare(l, "ready", true);
            wait(100);
            compare(cfg.password, "old");
            compare(cfg.passwordSaved, 0);
            compare(l.password, "old");
        }
        function test_refused() {
            const l = start({ passwordSaved: 5 }, { allows: false });
            tryCompare(l, "problem", "KWALLET_LOCKED");
            verify(!l.ready);
            wallet.allows = true;
            wallet.entries = { "http://one/api": "secret" };
            l.load();
            tryCompare(l, "ready", true);
            compare(l.problem, "");
            compare(l.password, "secret");
        }
        function test_no_wallet_module() {
            const l = createTemporaryObject(login, root, { cfg: createTemporaryObject(configuration, root, { passwordSaved: 5 }) });
            l.store.wallet = null;
            tryCompare(l, "problem", "KWALLET_LOCKED");
        }
        // The password of one address must never be used for another
        function test_other_address() {
            const l = start({ passwordSaved: 5 }, { entries: { "http://one/api": "secret" } });
            tryCompare(l, "password", "secret");
            cfg.address = "http://two";
            compare(l.password, "");
            verify(!l.ready);
            tryCompare(l, "ready", true);
            compare(l.password, "");
        }
    }
}
