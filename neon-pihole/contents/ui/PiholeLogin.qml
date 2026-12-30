// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import "pihole.js" as Pihole

// The password the widget logs in with: from KWallet, or from Plasma's settings if the
// user chose that. A password that's in the settings without that choice, as older
// versions left it, is moved to KWallet.
Item {
    id: login

    required property var cfg            // Plasmoid.configuration
    readonly property alias store: vault

    readonly property string api: Pihole.apiOf(cfg.address)
    // At once, or the new address would get the password of the old one
    onApiChanged: { ready = false; password = ""; }
    property string password: ""
    property bool ready: false           // password is known, or there is none
    property string problem: ""
    property int loads: 0                // replies to an older request are ignored

    visible: false

    function use(text) {
        password = text;
        problem = "";
        ready = true;
    }

    function load() {
        const mine = ++loads;
        if (cfg.passwordInSettings) {
            use(cfg.password);
        } else if (cfg.password !== "") {
            use(cfg.password);
            move(api, cfg.password);
        } else if (cfg.passwordSaved === 0) {
            use("");
        } else {
            vault.read(api, text => {
                if (mine !== login?.loads)
                    return;
                vault.close();
                if (text !== null) {
                    use(text);
                    return;
                }
                ready = false;
                problem = "KWALLET_LOCKED";
            });
        }
    }

    // Only takes the password out of the settings once KWallet has given it back
    function move(key, text) {
        vault.open(ok => {
            if (!ok)
                return;
            vault.write(key, text, () => vault.read(key, back => {
                vault.close();
                if (back !== text || cfg.password !== text || cfg.passwordInSettings)
                    return;
                cfg.passwordSaved = Math.floor(Date.now() / 1000);
                cfg.password = "";
            }));
        });
    }

    // Together, as these change one after the other when settings are applied
    readonly property var watched: [api, cfg.password, cfg.passwordInSettings, cfg.passwordSaved]
    onWatchedChanged: Qt.callLater(load)

    PasswordStore { id: vault }

    // After a no, don't keep asking: wait until KWallet is opened some other way
    Timer {
        interval: 10000
        repeat: true
        running: login.problem === "KWALLET_LOCKED" && vault.wallet !== null
        onTriggered: vault.wallet.call("isOpen", [vault.name], open => {
            if (open === true && !vault.wasOpen)
                login?.load();
        })
    }
}
