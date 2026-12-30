// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

import QtQuick
import QtQuick.Layouts

// Blinking "NO SIGNAL" with the reason below it, sized to the space it gets.
Item {
    id: message

    required property var host           // the NeonCore
    property string reason: host.offlineText
    property real maxU: 20
    readonly property real u: Math.max(3, Math.min(maxU, width / 12, height / 3.8))

    Layout.fillWidth: true
    Layout.fillHeight: true

    Column {
        anchors.centerIn: parent
        spacing: message.u * 0.2

        Text {
            width: message.width * 0.94
            horizontalAlignment: Text.AlignHCenter
            fontSizeMode: Text.HorizontalFit        // translations can be longer
            minimumPixelSize: 5
            textFormat: Text.PlainText
            text: i18n("NO SIGNAL")
            font.family: message.host.fontFamily
            font.bold: true
            font.letterSpacing: message.u * 0.15
            font.pixelSize: message.u * 1.8
            color: message.host.accent
            opacity: message.host.blink ? 1 : 0.7
        }
        Text {
            width: message.width * 0.94
            horizontalAlignment: Text.AlignHCenter
            fontSizeMode: Text.HorizontalFit        // translations can be longer
            minimumPixelSize: 5
            textFormat: Text.PlainText
            text: "// " + message.reason
            font.family: message.host.fontFamily
            font.pixelSize: message.u * 0.75
            color: message.host.withAlpha(message.host.primary, 0.8)
        }
    }
}
