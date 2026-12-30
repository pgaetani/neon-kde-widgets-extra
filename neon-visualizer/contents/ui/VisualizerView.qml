// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Desktop / popup view: header, spectrum and frequency scale. Small widgets leave out
// the scale, then the header; narrow ones the status text.
Item {
    id: full

    required property var host           // the NeonCore
    required property var look           // drawing settings, see main.qml
    required property var source         // the AudioSource

    readonly property real gu: Kirigami.Units.gridUnit
    readonly property bool offline: host.offlineText !== ""
    readonly property int side: look.layout === 2 ? 0 : look.side    // a ring has no sides
    readonly property bool sideways: side >= 2
    readonly property bool narrow: width < gu * 11
    readonly property bool slim: !host.headerEnabled || height < gu * 5 || width < gu * 5
    readonly property bool scaleShown: look.showScale && look.layout !== 2 && !offline
                                       && (sideways ? height >= Math.max(gu * 9, u * 20) && width >= gu * 5
                                                    : height >= gu * 6.5 && !narrow)
    readonly property real u: Math.max(3, Math.min(gu * 1.1, height / (slim ? 4 : 8),
                                                   width / (slim ? 4 : narrow ? 11 : 19)))

    Layout.preferredWidth: gu * 24
    Layout.preferredHeight: gu * 12
    Layout.minimumWidth: gu * 2
    Layout.minimumHeight: gu * 1.5

    function hertz(f) { return f >= 1000 ? +(f / 1000).toFixed(1) + " KHZ" : f + " HZ"; }

    NeonFrame {
        anchors.fill: parent
        host: full.host
        u: full.u

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: full.u * (Math.min(full.width, full.height) < full.gu * 5 ? 0.5 : 0.9)
            spacing: full.u * 0.55

            NeonHeader {
                visible: !full.slim
                host: full.host
                u: full.u
                status: full.narrow ? "" : full.host.statusText
            }
            NeonNoSignal {
                visible: full.offline
                host: full.host
                maxU: full.gu * 1.5
            }
            Item {
                id: area
                visible: !full.offline
                Layout.fillWidth: true
                Layout.fillHeight: true

                // The scale takes a strip along the side the bars start from
                readonly property int strip: full.scaleShown ? Math.ceil(scaleRow.implicitHeight + full.u * 0.35) : 0

                Turned {
                    anchors.fill: parent
                    anchors.bottomMargin: full.side === 0 ? area.strip : 0
                    anchors.topMargin: full.side === 1 ? area.strip : 0
                    anchors.leftMargin: full.side === 2 ? area.strip : 0
                    anchors.rightMargin: full.side === 3 ? area.strip : 0
                    side: full.side

                    Spectrum {
                        anchors.fill: parent
                        host: full.host
                        source: full.source
                        layout: full.look.layout
                        coloring: full.look.coloring
                        showPeaks: full.look.showPeaks
                        u: full.u
                    }
                }
                RowLayout {
                    id: scaleRow
                    visible: full.scaleShown
                    width: full.sideways ? area.height : area.width
                    height: implicitHeight
                    // Sideways it reads from top to bottom
                    transformOrigin: Item.TopLeft
                    rotation: full.sideways ? 90 : 0
                    x: full.side === 2 ? height : full.side === 3 ? area.width : 0
                    y: full.side === 0 ? area.height - height : 0
                    spacing: 0
                    Repeater {
                        model: full.source.stereo
                               ? ["L // " + full.hertz(full.source.highFrequency), full.hertz(full.source.lowFrequency),
                                  full.hertz(full.source.highFrequency) + " // R"]
                               : [full.hertz(full.source.lowFrequency), "", full.hertz(full.source.highFrequency)]
                        Text {
                            required property int index
                            required property string modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1             // three equal parts
                            text: modelData
                            textFormat: Text.PlainText
                            horizontalAlignment: [Text.AlignLeft, Text.AlignHCenter, Text.AlignRight][index]
                            font.family: full.host.fontFamily
                            font.pixelSize: full.u * 0.7
                            color: full.host.withAlpha(full.host.primary, 0.6)
                        }
                    }
                }
            }
        }
    }
}
