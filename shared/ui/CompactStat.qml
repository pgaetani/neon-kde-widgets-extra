// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

import QtQuick

// Label and value only (tiny view and panel).
Row {
    id: stat
    property string label
    property string valueText
    property var valueColor: null        // null = the alert state's
    property bool warn: false
    property bool crit: false
    property color primary: "cyan"
    property color accent: "magenta"
    property color warning: "magenta"
    property color critical: "red"
    property string fontFamily: "monospace"
    property real pixelSize: 12
    property real room: Infinity         // width to stay within, with smaller text if needed
    readonly property real natural: labelSize.advanceWidth + valueSize.advanceWidth + pixelSize * 0.35
    readonly property real size: pixelSize * Math.min(1, room / Math.max(1, natural))
    spacing: size * 0.3

    // Fonts only come in whole pixels: rounding up would make it too wide again
    function fitted(wanted) { return size < pixelSize ? Math.floor(wanted) : wanted; }

    TextMetrics {
        id: labelSize
        font.family: stat.fontFamily
        font.pixelSize: stat.pixelSize * 0.75
        text: stat.label
    }
    TextMetrics {
        id: valueSize
        font.family: stat.fontFamily
        font.bold: true
        font.pixelSize: stat.pixelSize
        text: stat.valueText
    }

    Text {
        text: stat.label
        textFormat: Text.PlainText
        font.family: stat.fontFamily
        font.pixelSize: Math.max(1, stat.fitted(stat.size * 0.75))
        color: stat.accent
        anchors.baseline: valueLabel.baseline
    }
    Text {
        id: valueLabel
        text: stat.valueText
        textFormat: Text.PlainText
        font.family: stat.fontFamily
        font.bold: true
        font.features: { "tnum": 1 }
        font.pixelSize: Math.max(1, stat.fitted(stat.size))
        color: stat.valueColor ?? (stat.crit ? stat.critical : stat.warn ? stat.warning : stat.primary)
    }
}
