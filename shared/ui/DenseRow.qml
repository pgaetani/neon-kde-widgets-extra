// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

import QtQuick
import QtQuick.Layouts

// One metric on a single line (dense view): marker, short label, bar, value.
RowLayout {
    id: dense
    property string label
    property string valueText
    property var valueColor: null        // null = the alert state's
    property real fraction: NaN
    property string trendText            // before the value, for rows without a bar
    property var trendColor: null        // null = the normal color
    property bool hasTrend: false        // keeps its room, so the rows line up
    property bool hasBar: true           // false: dots instead of the bar
    property bool warn: false
    property bool crit: false
    property bool blink: false
    property real u: 8
    property color primary: "cyan"
    property color warning: "magenta"
    property color critical: "red"
    property int barStyle: 0
    property string fontFamily: "monospace"
    readonly property color tone: crit ? critical : warn ? warning : primary

    Layout.fillWidth: true
    spacing: u * 0.5

    Rectangle {
        Layout.preferredWidth: Math.max(2, dense.u * 0.22)
        Layout.preferredHeight: dense.u * 0.8
        color: dense.tone
        opacity: dense.crit && dense.blink ? 0.2 : 1
    }
    Text {
        Layout.preferredWidth: dense.u * (dense.hasTrend ? 4.4 : 3.6)
        text: dense.label
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.family: dense.fontFamily
        font.bold: true
        font.pixelSize: dense.u * 0.75
        color: dense.primary
        opacity: 0.85
    }
    Text {
        visible: !dense.hasBar
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        text: "·".repeat(80)
        textFormat: Text.PlainText
        clip: true
        font.family: dense.fontFamily
        font.pixelSize: dense.u * 0.75
        color: Qt.rgba(dense.primary.r, dense.primary.g, dense.primary.b, 0.35)
    }
    SegmentBar {
        visible: dense.hasBar
        Layout.fillWidth: true
        Layout.preferredHeight: Math.max(3, dense.u * 0.5)
        fraction: dense.fraction
        u: dense.u
        tone: dense.tone
        primary: dense.primary
        style: dense.barStyle
    }
    Text {
        visible: dense.hasTrend
        Layout.preferredWidth: dense.u * 3.5
        text: dense.trendText
        textFormat: Text.PlainText
        horizontalAlignment: Text.AlignRight
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: Math.max(6, font.pixelSize * 0.6)
        font.family: dense.fontFamily
        font.pixelSize: dense.u * 0.68
        color: dense.trendColor ?? dense.primary
    }
    Text {
        Layout.preferredWidth: dense.u * 4.6
        text: dense.valueText
        textFormat: Text.PlainText
        horizontalAlignment: Text.AlignRight
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: Math.max(6, font.pixelSize * 0.6)
        font.family: dense.fontFamily
        font.bold: true
        font.features: { "tnum": 1 }
        font.pixelSize: dense.u * 1.05
        color: dense.valueColor ?? dense.tone
        opacity: dense.crit && dense.blink ? 0.35 : 1
    }
}
