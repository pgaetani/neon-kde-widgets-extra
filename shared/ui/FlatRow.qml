// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import "fit.js" as Fit

// A metric that isn't "x of y", so it has no bar: a plain number, or an on/off switch.
// style (numbers): 0 leader dots, 1 digit cells, 2 plate
RowLayout {
    id: row
    property string label
    property string subText              // small text below the label
    property string trendText            // before the detail, in its own color
    property var trendColor: null        // null = like the detail
    property var details: [""]           // the detail, and shorter versions of it for less room
    // { level, scale }: which of the details, at what part of its size. The view passes one
    // to give several rows the same; null = what fits this row best.
    property var sharedFit: null
    property string valueText
    property var valueColor: null        // null = the alert state's
    property string digits               // full number for the digit cells; "" = valueText
    property var options: []             // switch positions, e.g. ["ON", "OFF"]; empty = number
    property bool warn: false
    property bool crit: false
    property bool blink: false
    property real u: 8
    property color primary: "cyan"
    property color warning: "magenta"
    property color critical: "red"
    property int style: 0
    property string fontFamily: "monospace"

    readonly property color tone: crit ? critical : warn ? warning : primary
    readonly property color valueTone: valueColor ?? tone

    // ---- how much of the detail fits ----
    // Depends only on the texts and the row's width, never on the outcome
    readonly property real valueWidth: isSwitch ? switchRow.implicitWidth : isCells ? cellRow.implicitWidth
                                     : isPlate ? plate.implicitWidth : plainValue.implicitWidth
    readonly property real room: width - marker.Layout.preferredWidth - valueWidth - u - spacing * 4   // u: dots
    function detailAt(level) { return details[Math.min(level, details.length - 1)]; }
    function widthOf(text) { return text === "" ? 0 : detailMetrics.advanceWidth(text) + 2; }
    // For each version of the detail, the scale at which it fits
    readonly property var fits: details.map((d, i) => {
        const needed = widthOf([trendText, d].filter(t => t).join(" "));
        const scale = needed > 0 ? (room - labelWidth) / needed : 1;
        // Small fonts don't shrink in exact proportion, so leave a margin
        return scale < 1 ? scale * 0.94 : scale;
    })
    // Long names give way to the value and the trend
    readonly property real labelWidth: Math.min(Math.max(labelText.implicitWidth, subLabel.implicitWidth),
                                                Math.max(u * 3, room - widthOf(trendText) * Fit.MIN_SCALE))
    // Applied after the layout is done: resizing the texts during it would start it over
    property var ownFit: ({ level: 0, scale: 1 })
    property real appliedLabelWidth: labelText.implicitWidth
    readonly property var fit: sharedFit ?? ownFit
    function applyFit() {
        ownFit = Fit.best([fits]);
        appliedLabelWidth = labelWidth;
    }
    onFitsChanged: fitting.restart()
    onLabelWidthChanged: fitting.restart()
    Component.onCompleted: fitting.restart()
    // Not Qt.callLater: that still runs when the row is removed in the meantime
    Timer { id: fitting; interval: 0; onTriggered: row.applyFit() }
    readonly property string detailText: detailAt(fit.level)
    readonly property string fullDetail: [trendText, detailText].filter(t => t).join(" ")
    FontMetrics {
        id: detailMetrics
        font.family: row.fontFamily
        font.pixelSize: Math.max(1, row.u * 0.78)
    }
    readonly property bool isSwitch: options.includes(valueText)
    readonly property bool isCells: !isSwitch && style === 1 && /\d/.test(valueText)
    readonly property bool isPlate: !isSwitch && !isCells && (style === 2 || options.length > 0)
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }

    Layout.fillWidth: true
    spacing: u * 0.5

    Rectangle {
        id: marker
        Layout.preferredWidth: Math.max(2, row.u * 0.22)
        Layout.preferredHeight: row.u * 0.95
        color: row.tone
        opacity: row.crit && row.blink ? 0.2 : 1
    }
    Column {
        Text {
            id: labelText
            width: Math.min(implicitWidth, row.appliedLabelWidth)
            elide: Text.ElideRight
            text: row.label
            textFormat: Text.PlainText
            font.family: row.fontFamily
            font.bold: true
            font.pixelSize: row.u * 0.85
            font.letterSpacing: row.u * 0.06
            color: row.primary
            opacity: 0.85
        }
        Text {
            id: subLabel
            visible: text !== ""
            width: Math.min(implicitWidth, row.appliedLabelWidth)
            elide: Text.ElideRight
            text: row.subText
            textFormat: Text.PlainText
            font.family: row.fontFamily
            font.pixelSize: row.u * 0.6
            color: row.alpha(row.primary, 0.65)
        }
    }
    Text {
        Layout.fillWidth: true
        Layout.preferredWidth: row.u
        Layout.minimumWidth: row.u
        text: "·".repeat(80)
        textFormat: Text.PlainText
        clip: true
        font.family: row.fontFamily
        font.pixelSize: row.u * 0.78
        color: row.alpha(row.primary, 0.35)
    }
    Text {
        visible: text !== ""
        // Shrunk and shortened by `fit`; elided if that isn't enough
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.preferredWidth: Math.ceil(row.widthOf(row.fullDetail) * (row.sharedFit?.scale ?? 1))
        Layout.maximumWidth: Math.ceil(row.widthOf(row.fullDetail) * (row.sharedFit?.scale ?? 1))
        Layout.maximumHeight: row.u * 1.2
        readonly property bool twoColors: row.trendText !== "" && row.trendColor !== null
        function escaped(t) { return t.replace(/&/g, "&amp;").replace(/</g, "&lt;"); }
        textFormat: twoColors ? Text.StyledText : Text.PlainText
        text: twoColors ? "<font color=\"" + row.trendColor + "\">" + escaped(row.trendText) + "</font> " + escaped(row.detailText)
                        : row.fullDetail
        font.family: row.fontFamily
        // A shared size is the same in every row; a row on its own finds its exact fit
        font.pixelSize: Math.max(1, Math.floor(row.u * 0.78 * (row.sharedFit?.scale ?? 1)))
        fontSizeMode: row.sharedFit ? Text.FixedSize : Text.HorizontalFit
        minimumPixelSize: Math.max(6, Math.round(font.pixelSize * Fit.MIN_SCALE))
        color: row.alpha(row.primary, 0.8)
        horizontalAlignment: Text.AlignRight
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    // ---- switch: the active position is lit ----
    Row {
        id: switchRow
        visible: row.isSwitch
        spacing: Math.max(1, Math.round(row.u * 0.14))
        Repeater {
            model: row.isSwitch ? row.options : []
            Rectangle {
                id: position
                required property string modelData
                readonly property bool lit: modelData === row.valueText
                width: Math.round(Math.max(row.u * 2.2, positionText.implicitWidth + row.u * 0.7))
                height: Math.round(row.u * 1.35)
                color: lit ? row.tone : row.alpha(row.primary, 0.06)
                border.width: 1
                border.color: lit ? row.tone : row.alpha(row.primary, 0.25)
                opacity: lit && row.crit && row.blink ? 0.35 : 1
                Text {
                    id: positionText
                    anchors.centerIn: parent
                    text: position.modelData
                    textFormat: Text.PlainText
                    font.family: row.fontFamily
                    font.bold: true
                    font.pixelSize: row.u * 0.9
                    color: position.lit ? "#05050f" : row.alpha(row.primary, 0.35)
                }
            }
        }
    }

    // ---- digit cells: one box per digit ----
    Row {
        id: cellRow
        visible: row.isCells
        spacing: Math.max(1, Math.round(row.u * 0.1))
        Repeater {
            model: row.isCells ? (row.digits || row.valueText).split("") : []
            Rectangle {
                id: cell
                required property string modelData
                readonly property bool boxed: /[0-9A-Za-z]/.test(modelData)
                width: Math.round(row.u * (boxed ? 0.85 : 0.4))
                height: Math.round(row.u * 1.45)
                color: boxed ? row.alpha(row.valueTone, 0.13) : "transparent"
                Rectangle {                          // split line, like a flip counter
                    visible: cell.boxed
                    width: parent.width
                    height: 1
                    y: Math.round(parent.height / 2)
                    color: Qt.rgba(0, 0, 0, 0.5)
                }
                Rectangle {
                    visible: cell.boxed
                    width: parent.width
                    height: Math.max(1, Math.round(row.u * 0.1))
                    anchors.bottom: parent.bottom
                    color: row.alpha(row.valueTone, 0.6)
                }
                Text {
                    anchors.centerIn: parent
                    text: cell.modelData
                    textFormat: Text.PlainText
                    font.family: row.fontFamily
                    font.bold: true
                    font.pixelSize: row.u * 1.05
                    color: row.valueTone
                }
            }
        }
    }

    // ---- plate: outlined tag with cut corners, like the frame ----
    Item {
        id: plate
        visible: row.isPlate
        implicitWidth: Math.round(plateText.implicitWidth + row.u * 1.5)
        implicitHeight: Math.round(row.u * 1.55)
        readonly property real cut: row.u * 0.45
        Shape {
            anchors.fill: parent
            layer.enabled: true
            layer.samples: 4
            ShapePath {
                strokeColor: row.alpha(row.valueTone, 0.8)
                strokeWidth: 1
                fillColor: row.alpha(row.valueTone, 0.15)
                startX: plate.cut; startY: 0.5
                PathLine { x: plate.width - 0.5; y: 0.5 }
                PathLine { x: plate.width - 0.5; y: plate.height - plate.cut }
                PathLine { x: plate.width - plate.cut; y: plate.height - 0.5 }
                PathLine { x: 0.5; y: plate.height - 0.5 }
                PathLine { x: 0.5; y: plate.cut }
                PathLine { x: plate.cut; y: 0.5 }
            }
        }
        Text {
            id: plateText
            anchors.centerIn: parent
            text: row.valueText
            textFormat: Text.PlainText
            font.family: row.fontFamily
            font.bold: true
            font.pixelSize: row.u * 1.1
            color: row.valueTone
            opacity: row.crit && row.blink ? 0.35 : 1
        }
    }

    // ---- leader dots: just the value ----
    Text {
        id: plainValue
        visible: !row.isSwitch && !row.isCells && !row.isPlate
        text: row.valueText
        textFormat: Text.PlainText
        font.family: row.fontFamily
        font.bold: true
        font.features: { "tnum": 1 }
        font.pixelSize: row.u * 1.35
        color: row.valueTone
        opacity: row.crit && row.blink ? 0.35 : 1
    }
}
