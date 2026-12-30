// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

// Stands in for Wallet.qml, and so for KWallet
QtObject {
    property bool enabled: true
    property bool allows: true           // what the user says when asked for permission
    property bool keeps: true            // false = loses what's written
    property bool open: true
    property var entries: ({})
    property var calls: []

    function call(member, args, done) {
        calls = calls.concat([member]);
        let reply;
        if (member === "isEnabled")
            reply = enabled;
        else if (member === "networkWallet")
            reply = "testwallet";
        else if (member === "isOpen")
            reply = open;
        else if (member === "open")
            reply = allows ? 7 : -1;
        else if (args[0] === 7) {
            const key = args[2];
            if (member === "writePassword") {
                if (keeps)
                    entries[key] = args[3];
                reply = 0;
            } else if (member === "readPassword") {
                reply = entries[key] ?? "";
            } else if (member === "removeEntry") {
                delete entries[key];
                reply = 0;
            }
        }
        // Later, like a real reply
        if (done)
            Qt.callLater(() => done(reply));
    }
}
