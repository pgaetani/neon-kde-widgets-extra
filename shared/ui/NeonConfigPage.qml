// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

// Settings page with a "Reset to Defaults" button.
// List the page's settings in settingKeys and declare a `cfg_<name>Default`
// property for each: Plasma passes every setting's default value that way.
KCM.SimpleKCM {
    id: base

    property var settingKeys: []

    readonly property bool allDefault: settingKeys.every(k =>
        base["cfg_" + k + "Default"] === undefined
        || String(base["cfg_" + k]) === String(base["cfg_" + k + "Default"]))

    // For names from outside in lists and buttons, which show HTML as such: a name with an
    // <img> in it would load that from anywhere. Labels use textFormat: Text.PlainText.
    function plain(text) { return String(text).replace(/</g, "‹"); }

    function resetToDefaults() {
        for (const k of settingKeys) {
            const d = base["cfg_" + k + "Default"];
            if (d !== undefined)
                base["cfg_" + k] = d;
        }
    }

    footer: QQC2.Control {
        padding: Kirigami.Units.largeSpacing
        contentItem: RowLayout {
            Item { Layout.fillWidth: true }
            QQC2.Button {
                text: i18n("Reset to Defaults")
                icon.name: "edit-reset"
                enabled: !base.allDefault
                onClicked: base.resetToDefaults()
            }
        }
    }
}
