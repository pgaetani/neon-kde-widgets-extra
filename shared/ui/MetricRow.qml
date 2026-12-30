// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

import QtQuick
import QtQuick.Layouts

// One metric: label, detail, value and bar.
ColumnLayout {
    id: row
    property string label
    property string detailText
    property string valueText
    property real fraction: NaN      // 0..1, NaN = no data yet
    property bool warn: false
    property bool crit: false
    property bool blink: false
    property real u: 8
    property real minText: 8
    property color primary: "cyan"
    property color warning: "magenta"
    property color critical: "red"
    property int barStyle: 0
    property string fontFamily: "monospace"

    readonly property color tone: crit ? critical : warn ? warning : primary

    Layout.fillWidth: true
    spacing: u * 0.3

    RowLayout {
        Layout.fillWidth: true
        spacing: row.u * 0.5

        Rectangle {
            Layout.preferredWidth: Math.max(2, row.u * 0.22)
            Layout.preferredHeight: row.u * 0.95
            color: row.tone
            opacity: row.crit && row.blink ? 0.2 : 1
        }
        Text {
            id: labelText
            text: row.label
            textFormat: Text.PlainText
            font.family: row.fontFamily
            font.bold: true
            font.pixelSize: Math.max(row.minText, row.u * 0.85)
            font.letterSpacing: row.u * 0.06
            color: row.primary
            opacity: 0.85
        }
        Text {
            // Take only the space left between label and value, and shrink the
            // font to fit it. Elide only if it still doesn't fit at the minimum size.
            // With shrink-to-fit, Text can report a taller implicit height than it
            // draws, which would make the whole row taller; cap it at the label line.
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.maximumHeight: labelText.implicitHeight
            text: row.detailText
            textFormat: Text.PlainText
            font.family: row.fontFamily
            font.features: { "tnum": 1 }
            font.pixelSize: Math.max(row.minText, row.u * 0.78)
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: Math.max(6, Math.round(font.pixelSize * 0.55))
            color: Qt.rgba(row.primary.r, row.primary.g, row.primary.b, 0.8)
            horizontalAlignment: Text.AlignRight
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideLeft
        }
        Text {
            text: row.valueText
            textFormat: Text.PlainText
            font.family: row.fontFamily
            font.bold: true
            font.features: { "tnum": 1 }
            font.pixelSize: Math.max(row.minText, row.u * 1.35)
            color: row.tone
            opacity: row.crit && row.blink ? 0.35 : 1
            horizontalAlignment: Text.AlignRight
            // Fixed width so the bar layout doesn't jump as digits change
            Layout.minimumWidth: row.u * 4.2
        }
    }

    SegmentBar {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.max(3, row.u * 0.55)
        fraction: row.fraction
        u: row.u
        tone: row.tone
        primary: row.primary
        style: row.barStyle
    }
}
