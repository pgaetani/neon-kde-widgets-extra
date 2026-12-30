// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "board.js" as Board

// Desktop / popup view: the departure board, with as many rows as fit.
// Narrow widgets leave out the less important columns.
Item {
    id: full

    required property var host           // the NeonCore
    required property var board

    readonly property real gu: Kirigami.Units.gridUnit
    readonly property bool offline: host.offlineText !== ""
    readonly property bool listShown: !offline && board.rows.length > 0
    readonly property real u: Math.max(gu * 0.6, Math.min(gu * 1.1, width / 40))

    FontMetrics {
        id: fm
        font.family: full.host.fontFamily
        font.pixelSize: 100
    }
    readonly property real lineF: Math.max(1, fm.height / 100)
    readonly property real charF: fm.advanceWidth("0") / 100
    function chars(n, size) { return Math.ceil((n + 0.3) * charF * size); }

    // Whole pixels, like the fonts, so that the columns fit their text
    readonly property int textSize: Math.round(u * 0.95)
    readonly property int smallSize: Math.round(u * 0.75)
    readonly property real rowHeight: Math.ceil(textSize * lineF + u * 0.45)
    readonly property bool headerShown: host.headerEnabled && height >= gu * 6
    readonly property bool titlesShown: height >= gu * 9
    readonly property bool tagShown: width >= u * 24
    readonly property bool placeShown: board.showPlace && width >= u * 36
    readonly property bool countdownShown: board.showCountdown && width >= u * 20
    readonly property bool trackShown: board.rows.some(d => d.track)

    Layout.preferredWidth: gu * 28
    Layout.preferredHeight: gu * 18
    Layout.minimumWidth: gu * 11
    Layout.minimumHeight: gu * 4

    // One line of the board: the column titles or a departure
    component Cell: Text {
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.family: full.host.fontFamily
        font.pixelSize: full.textSize
        font.features: { "tnum": 1 }
        color: full.host.primary
    }
    component Line: RowLayout {
        id: line
        property var d: null             // null = the column titles
        readonly property bool title: d === null
        readonly property bool off: d?.cancelled ?? false
        readonly property real size: title ? full.smallSize : full.textSize
        readonly property color ink: title || off ? full.host.withAlpha(full.host.primary, 0.5) : full.host.primary

        spacing: full.u * 0.6

        Cell {
            Layout.preferredWidth: full.chars(5, full.textSize)
            text: line.title ? i18nc("@title:column of a departure, max 5 letters", "TIME") : full.board.clock(line.d.planned)
            font.pixelSize: line.size
            font.strikeout: line.off
            color: line.ink
        }
        Cell {
            Layout.preferredWidth: full.chars(3, full.textSize)
            text: line.title ? "" : line.off ? "✕" : Board.delayText(line.d)
            font.pixelSize: line.size
            font.bold: true
            color: line.off ? full.host.critical : full.host.warning
        }
        Cell {
            visible: full.tagShown
            Layout.preferredWidth: full.chars(3, full.smallSize)
            text: line.title ? "" : line.d.tag
            font.pixelSize: full.smallSize
            color: full.host.withAlpha(full.host.primary, 0.5)
        }
        Cell {
            Layout.preferredWidth: full.chars(5, full.textSize)
            text: line.title ? i18nc("@title:column train or bus line, max 5 letters", "LINE") : line.d.line
            font.pixelSize: line.size
            font.bold: !line.title
            color: line.title || line.off ? line.ink : full.host.accent
        }
        Cell {
            Layout.fillWidth: true
            Layout.preferredWidth: 1             // the rest, whatever the text
            Layout.horizontalStretchFactor: 3
            text: line.title ? i18nc("@title:column destination", "TO") : line.d.to
            font.pixelSize: line.size
            font.strikeout: line.off
            color: line.ink
        }
        Cell {
            visible: full.placeShown
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.horizontalStretchFactor: 2
            text: line.title ? i18nc("@title:column station or stop", "FROM") : line.d.place
            font.pixelSize: full.smallSize
            color: full.host.withAlpha(full.host.primary, line.title ? 0.5 : 0.7)
        }
        Cell {
            visible: full.trackShown
            Layout.preferredWidth: full.chars(4, full.textSize)
            text: line.title ? i18nc("@title:column platform, max 5 letters", "PLAT") : line.d.track
            font.pixelSize: line.size
            horizontalAlignment: Text.AlignRight
            color: !line.title && line.d.trackChanged && !line.off ? full.host.warning : line.ink
        }
        Cell {
            visible: full.countdownShown
            Layout.preferredWidth: full.chars(5, full.textSize)
            text: line.title ? i18nc("@title:column minutes until departure, max 5 letters", "IN")
                  : line.off ? i18nc("cancelled departure, max 5 letters", "CANC")
                  : Board.countdown(line.d.minutes) || i18nc("a departure, max 5 letters", "NOW")
            font.pixelSize: line.size
            font.bold: !line.title
            horizontalAlignment: Text.AlignRight
            color: line.off ? full.host.critical : line.d?.hurry ? full.host.warning : line.ink
            // Dimmed: only known from the timetable
            opacity: line.title || line.off || line.d.live ? 1 : 0.55
        }
    }

    NeonFrame {
        anchors.fill: parent
        host: full.host
        u: full.u

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: full.u * 0.9
            spacing: full.u * 0.4

            NeonHeader {
                visible: full.headerShown
                host: full.host
                u: full.u
            }

            // ---- no data ----
            NeonNoSignal {
                visible: full.offline
                host: full.host
                maxU: full.gu * 1.5
                TapHandler {
                    enabled: full.board.stops.length === 0
                    onTapped: full.board.configure()
                }
            }
            Text {
                visible: !full.offline && !full.listShown
                Layout.fillWidth: true
                Layout.fillHeight: true
                text: full.board.waiting ? i18n("CONNECTING…") : i18n("NO DEPARTURES")
                textFormat: Text.PlainText
                font.family: full.host.fontFamily
                font.pixelSize: full.u * 1.35
                color: full.host.accent
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }

            // ---- board ----
            Line {
                visible: full.listShown && full.titlesShown
                Layout.fillWidth: true
            }
            Item {
                id: area
                visible: full.listShown
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                Column {
                    width: parent.width
                    Repeater {
                        // A number, so that rows are updated instead of rebuilt
                        model: Math.min(full.board.rows.length, Math.max(1, Math.floor(area.height / full.rowHeight)))
                        Item {
                            id: row
                            required property int index
                            readonly property var d: full.board.rows[index] ?? null
                            width: area.width
                            height: full.rowHeight

                            Rectangle {
                                width: parent.width
                                height: 1
                                color: full.host.withAlpha(full.host.primary, 0.15)
                            }
                            Line {
                                visible: row.d !== null
                                anchors.fill: parent
                                d: row.d
                            }
                        }
                    }
                }
            }

            // ---- stops that don't work ----
            Text {
                visible: full.listShown && full.titlesShown && text !== ""
                Layout.fillWidth: true
                text: full.board.failures
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.family: full.host.fontFamily
                font.pixelSize: full.smallSize
                color: full.host.warning
            }
        }
    }
}
