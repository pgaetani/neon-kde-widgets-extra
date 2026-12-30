// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import org.kde.plasma.workspace.dbus as DBus

// Calls KWallet over D-Bus. Loaded by PasswordStore, because the D-Bus module isn't
// there in every Plasma 6 version.
QtObject {
    // Without these, the module asks the service for them first and sends the call later:
    // out of order, and never if the settings page is closed by then
    readonly property var signatures: ({
        isEnabled: "()", networkWallet: "()", isOpen: "(s)", open: "(sxs)", close: "(ibs)",
        createFolder: "(iss)", readPassword: "(isss)", writePassword: "(issss)", removeEntry: "(isss)"
    })
    readonly property var types: ({
        s: v => new DBus.string(v), i: v => new DBus.int32(v), x: v => new DBus.int64(v), b: v => new DBus.bool(v)
    })

    // done(value): undefined if the call failed
    function call(member, args, done) {
        const signature = signatures[member];
        const reply = DBus.SessionBus.asyncCall({
            service: "org.kde.kwalletd6",
            path: "/modules/kwalletd6",
            iface: "org.kde.KWallet",
            member: member,
            signature: signature,
            arguments: args.map((a, i) => types[signature[i + 1]](a))
        });
        reply.finished.connect(() => {
            // Some types come wrapped in an object. An error has a value too: its text
            const value = reply.isError ? undefined : reply.value?.value ?? reply.value;
            reply.destroy();
            done?.(value);
        });
    }
}
