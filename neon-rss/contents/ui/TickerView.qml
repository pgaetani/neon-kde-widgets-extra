// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "playlist.js" as Playlist

// Desktop / popup view: the ticker, with a list of the latest headlines below it
// when there's room. Very low widgets show the ticker only, without a header.
Item {
    id: full

    required property var host           // the NeonCore
    required property var ticker
    required property var source         // the FeedSource

    readonly property real gu: Kirigami.Units.gridUnit
    readonly property bool offline: host.offlineText !== ""
    readonly property bool waiting: !offline && source.count === 0

    FontMetrics {
        id: fm
        font.family: full.host.fontFamily
        font.bold: true
        font.pixelSize: 100
    }
    readonly property real lineF: Math.max(1, fm.height / 100)

    // Heights in units of u (compare NeonMetricView)
    readonly property real tickerK: 1.35                             // text size
    readonly property real headerU: 0.85 * lineF + 1.15
    readonly property real chromeU: (0.4 + 0.5 + 0.9) * 2
    readonly property real slimU: (0.4 + 0.25 + 0.4) * 2 + tickerK * lineF
    readonly property real minU: gu * 0.6

    readonly property bool listShown: ticker.showList && width >= gu * 11 && height >= gu * 9
    readonly property real fullU: height / ((chromeU + headerU + tickerK * lineF) * 1.02)
    readonly property bool slim: !listShown && (!host.headerEnabled || fullU < minU)
    readonly property real u: Math.max(3, listShown ? Math.max(minU, Math.min(gu * 1.1, width / 32))
                                        : Math.min(width / 12, slim ? height / slimU : fullU))

    Layout.preferredWidth: gu * 26
    Layout.preferredHeight: ticker.showList ? gu * 18 : gu * 5
    Layout.minimumWidth: gu * 7
    Layout.minimumHeight: gu * 1.5

    NeonFrame {
        anchors.fill: parent
        host: full.host
        u: full.u
        contentMargin: full.u * (full.slim ? 0.25 : 0.5)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: full.u * (full.slim ? 0.4 : 0.9)
            spacing: full.u * 0.55

            NeonHeader {
                visible: !full.slim && full.host.headerEnabled
                host: full.host
                u: full.u
            }

            // ---- no data ----
            NeonNoSignal {
                visible: full.offline
                host: full.host
                maxU: full.gu * 1.5
                TapHandler {
                    enabled: full.source.wanted.length === 0
                    onTapped: full.ticker.configure()
                }
            }
            Text {
                visible: full.waiting
                Layout.fillWidth: true
                Layout.fillHeight: true
                text: i18n("CONNECTING…")
                textFormat: Text.PlainText
                font.family: full.host.fontFamily
                font.pixelSize: full.u * full.tickerK
                color: full.host.accent
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }

            // ---- ticker ----
            TickerStrip {
                visible: !full.offline && !full.waiting
                Layout.fillWidth: true
                Layout.fillHeight: !full.listShown
                host: full.host
                ticker: full.ticker
                feeds: full.source.feeds
                pixelSize: full.u * full.tickerK
                active: full.host.fullShown
            }

            // ---- latest headlines ----
            Rectangle {
                visible: list.visible
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: full.host.withAlpha(full.host.primary, 0.25)
            }
            ListView {
                id: list
                visible: full.listShown && !full.offline && !full.waiting
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                reuseItems: true
                model: visible ? Playlist.arrange(full.source.feeds, Playlist.NEWEST) : []

                delegate: Item {
                    id: line
                    required property var modelData
                    width: ListView.view.width
                    height: Math.ceil(full.u * 1.05 * full.lineF + full.u * 0.35)

                    Rectangle {
                        anchors.fill: parent
                        visible: lineMouse.containsMouse && line.modelData.link !== ""
                        color: full.host.withAlpha(full.host.primary, 0.12)
                    }
                    RowLayout {
                        anchors.fill: parent
                        spacing: full.u * 0.6
                        Text {
                            visible: full.ticker.showSource
                            Layout.preferredWidth: full.u * 5
                            text: line.modelData.source.toUpperCase()
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font.family: full.host.fontFamily
                            font.pixelSize: full.u * 0.75
                            color: full.host.accent
                        }
                        Text {
                            Layout.fillWidth: true
                            text: line.modelData.title
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font.family: full.host.fontFamily
                            font.pixelSize: full.u * 0.95
                            color: full.host.primary
                        }
                        Text {
                            visible: full.ticker.showAge
                            Layout.minimumWidth: full.u * 1.8
                            text: Playlist.age(line.modelData.time, full.ticker.now)
                            textFormat: Text.PlainText
                            horizontalAlignment: Text.AlignRight
                            font.family: full.host.fontFamily
                            font.pixelSize: full.u * 0.75
                            color: full.host.withAlpha(full.host.primary, 0.6)
                        }
                    }
                    MouseArea {
                        id: lineMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: line.modelData.link ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: full.ticker.open(line.modelData.link)
                        Accessible.role: Accessible.Link
                        Accessible.name: line.modelData.title
                        Accessible.onPressAction: full.ticker.open(line.modelData.link)
                    }
                }
            }

            // ---- feeds that don't work ----
            Text {
                visible: list.visible && text !== ""
                Layout.fillWidth: true
                text: full.source.feeds.filter(f => f.error).map(f => "// " + f.name + " " + full.host.say(f.error)).join("  ")
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.family: full.host.fontFamily
                font.pixelSize: full.u * 0.75
                color: full.host.warning
            }
        }
    }
}
