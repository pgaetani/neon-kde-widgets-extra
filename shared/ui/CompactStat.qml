// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

import QtQuick
import QtQuick.Layouts

// Label and value only (tiny view and panel).
Item {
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
    property real room: Infinity         // width to stay within
    // One line, or the label above the value if one line would need much smaller text
    readonly property real oneLine: labelSize.advanceWidth + valueSize.advanceWidth + pixelSize * 0.35
    readonly property bool stacked: room < oneLine * 0.75
    readonly property real natural: stacked ? Math.max(labelSize.advanceWidth, valueSize.advanceWidth) : oneLine
    readonly property real size: pixelSize * Math.min(1, room / Math.max(1, natural))

    implicitWidth: stacked ? Math.max(labelText.width, valueLabel.width) : labelText.width + size * 0.3 + valueLabel.width
    implicitHeight: valueLabel.height + (stacked ? labelText.height * 0.9 : 0)
    Layout.alignment: (stacked ? Qt.AlignHCenter : Qt.AlignLeft) | Qt.AlignVCenter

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
        id: labelText
        x: stat.stacked ? (stat.implicitWidth - width) / 2 : 0
        y: stat.stacked ? 0 : valueLabel.baselineOffset - baselineOffset
        text: stat.label
        textFormat: Text.PlainText
        font.family: stat.fontFamily
        font.pixelSize: Math.max(1, stat.fitted(stat.size * 0.75))
        color: stat.accent
    }
    Text {
        id: valueLabel
        x: stat.stacked ? (stat.implicitWidth - width) / 2 : labelText.width + stat.size * 0.3
        y: stat.stacked ? labelText.height * 0.9 : 0
        text: stat.valueText
        textFormat: Text.PlainText
        font.family: stat.fontFamily
        font.bold: true
        font.features: { "tnum": 1 }
        font.pixelSize: Math.max(1, stat.fitted(stat.size))
        color: stat.valueColor ?? (stat.crit ? stat.critical : stat.warn ? stat.warning : stat.primary)
    }
}
