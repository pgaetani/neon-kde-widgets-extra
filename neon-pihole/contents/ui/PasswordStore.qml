// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

// Keeps passwords in KWallet, one per Pi-hole address, so that a password is never sent
// to another server than the one it was entered for.
Item {
    id: store

    readonly property string app: "Neon Pi-hole"     // KWallet shows this when it asks for permission
    readonly property string folder: "Neon Pi-hole"

    property var wallet: loader.item     // replaced by the tests
    property int handle: -1              // of the open wallet
    property bool opening: false
    property bool refused: false         // the user said no, or it couldn't be opened
    property string name: "kdewallet"
    property bool wasOpen: false         // before asking for it: then a no was about this widget

    visible: false

    Loader { id: loader; source: "Wallet.qml" }

    // done(ok). Asks the user to unlock KWallet if needed.
    function open(done) {
        if (handle >= 0 || !wallet) {
            done(handle >= 0);
            return;
        }
        opening = true;
        const finish = value => {
            if (!store)                  // the settings page is closed
                return;
            handle = value ?? -1;
            opening = false;
            refused = handle < 0;
            done(handle >= 0);
        };
        wallet.call("isEnabled", [], enabled => {
            if (!store)
                return;
            if (enabled !== true) {
                finish(-1);
                return;
            }
            wallet.call("networkWallet", [], found => {
                if (!store)
                    return;
                if (found)               // else there's no wallet yet; opening the usual one lets the user make it
                    name = found;
                wallet.call("isOpen", [name], open => {
                    if (!store)
                        return;
                    wasOpen = open === true;
                    wallet.call("open", [name, 0, app], finish);
                });
            });
        });
    }
    function close() {
        if (handle >= 0)
            wallet?.call("close", [handle, false, app]);
        handle = -1;
    }

    // done(password): "" = none stored, null = KWallet can't be used now
    function read(key, done) {
        open(ok => {
            if (!ok) {
                done(null);
                return;
            }
            wallet.call("readPassword", [handle, folder, key, app], text => done(text ?? null));
        });
    }

    // With an open wallet these are sent at once, so they still work when the settings
    // page closes right after them. done(ok) is optional.
    function write(key, password, done) {
        wallet.call("createFolder", [handle, folder, app]);
        wallet.call("writePassword", [handle, folder, key, password, app], result => done?.(result === 0));
    }
    function remove(key) { wallet.call("removeEntry", [handle, folder, key, app]); }

    Component.onDestruction: close()
}
