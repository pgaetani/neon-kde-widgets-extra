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
    spacing: pixelSize * 0.3

    Text {
        text: stat.label
        font.family: stat.fontFamily
        font.pixelSize: stat.pixelSize * 0.75
        color: stat.accent
        anchors.baseline: valueLabel.baseline
    }
    Text {
        id: valueLabel
        text: stat.valueText
        font.family: stat.fontFamily
        font.bold: true
        font.features: { "tnum": 1 }
        font.pixelSize: stat.pixelSize
        color: stat.valueColor ?? (stat.crit ? stat.critical : stat.warn ? stat.warning : stat.primary)
    }
}
