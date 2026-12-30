// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Title line with a blinking marker and status text, and the divider below it.
ColumnLayout {
    id: header

    required property var host           // the NeonCore
    property real u: 10
    // Widgets with few contents get a large u. The title doesn't grow along, so that
    // it's the same size in widgets next to each other; small ones still shrink it.
    readonly property real size: Math.min(u, Kirigami.Units.gridUnit * 0.9)
    property string title: host.title
    property string status: host.statusText

    Layout.fillWidth: true
    spacing: size * 0.55

    // ---- header ----
    RowLayout {
        Layout.fillWidth: true
        spacing: header.size * 0.5

        Rectangle {
            Layout.preferredWidth: header.size * 0.45
            Layout.preferredHeight: header.size * 0.45
            color: header.host.accent
            opacity: header.host.blink ? 1 : 0.2
        }
        Text {
            Layout.fillWidth: true
            text: header.title
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.family: header.host.fontFamily
            font.pixelSize: header.size * 0.85
            font.letterSpacing: header.size * 0.08
            color: header.host.primary
            opacity: 0.8
        }
        Text {
            text: header.status
            textFormat: Text.PlainText
            font.family: header.host.fontFamily
            font.pixelSize: header.size * 0.85
            color: header.host.accent
        }
    }

    // ---- divider ----
    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.max(2, header.size * 0.12)
        Layout.topMargin: -header.size * 0.2
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 1
            color: header.host.withAlpha(header.host.primary, 0.4)
        }
        Rectangle {
            width: header.size * 3
            height: parent.height
            color: header.host.accent
        }
    }
}
