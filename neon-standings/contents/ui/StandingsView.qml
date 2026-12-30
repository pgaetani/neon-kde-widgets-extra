// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "standings.js" as Standings

// Desktop / popup view: the league table, with as many rows as fit.
// Narrow widgets leave out the less important columns.
Item {
    id: full

    required property var host           // the NeonCore
    required property var standings

    readonly property real gu: Kirigami.Units.gridUnit
    readonly property bool offline: host.offlineText !== ""
    readonly property bool tableShown: !offline && standings.rows.length > 0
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
    readonly property bool goalsShown: standings.showGoals && width >= u * 34
    readonly property bool resultsShown: standings.showResults && width >= u * 28
    readonly property bool playedShown: width >= u * 22
    readonly property bool differenceShown: standings.showDifference && width >= u * 18

    readonly property var visibleRows: Standings.visibleRows(
        standings.rows, standings.team, Math.max(1, Math.floor(area.height / rowHeight)))

    Layout.preferredWidth: gu * 28
    Layout.preferredHeight: gu * 32
    Layout.minimumWidth: gu * 10
    Layout.minimumHeight: gu * 4

    // The longest kind of name that fits for every team, so that they match
    function nameOf(row, width) {
        const fits = key => Math.max(...visibleRows.map(r => r[key].length)) * charF * textSize <= width;
        return fits("name") ? row.name : width >= 8 * charF * textSize ? row.shortName : row.code;
    }
    function zoneColor(zone) {
        switch (zone) {
        case "up": return standings.zoneColor;
        case "maybeUp": return host.withAlpha(standings.zoneColor, 0.45);
        case "down": return host.critical;
        case "maybeDown": return host.withAlpha(host.critical, 0.45);
        case "other": return host.withAlpha(host.primary, 0.6);
        }
        return "transparent";
    }

    // One line of the table: the column titles or a team
    component Cell: Text {
        property int size: 0                 // width in characters, 0 = the rest
        Layout.preferredWidth: size > 0 ? full.chars(size, full.textSize) : 1
        Layout.fillWidth: size === 0
        horizontalAlignment: size > 0 ? Text.AlignRight : Text.AlignLeft
        textFormat: Text.PlainText
        elide: size > 0 ? Text.ElideNone : Text.ElideRight
        font.family: full.host.fontFamily
        font.features: { "tnum": 1 }
    }
    component Line: RowLayout {
        id: line
        property var r: null             // null = the column titles
        readonly property bool title: r === null
        readonly property bool followed: r !== null && r.id === full.standings.team
        readonly property int size: title ? full.smallSize : full.textSize
        readonly property color ink: title ? full.host.withAlpha(full.host.primary, 0.5) : full.host.primary
        readonly property color dim: title ? ink : full.host.withAlpha(full.host.primary, 0.7)

        spacing: full.u * 0.6

        Cell {
            size: 2
            Layout.leftMargin: full.u * 0.5
            text: line.title ? "#" : line.r.rank
            font.pixelSize: line.size
            color: line.dim
        }
        Cell {
            id: nameCell
            text: line.title ? i18nc("@title:column", "TEAM") : full.nameOf(line.r, width)
            font.pixelSize: line.size
            font.bold: line.followed
            color: line.followed ? full.host.accent : line.ink
        }
        Cell {
            visible: full.playedShown
            size: 2
            text: line.title ? i18nc("@title:column matches played, max 2 letters", "P") : line.r.played
            font.pixelSize: line.size
            color: line.dim
        }
        Repeater {
            model: full.resultsShown ? [[i18nc("@title:column matches won, max 2 letters", "W"), "won"], [i18nc("@title:column matches drawn, max 2 letters", "D"), "drawn"],
                                           [i18nc("@title:column matches lost, max 2 letters", "L"), "lost"]] : []
            Cell {
                required property var modelData
                size: 2
                text: line.title ? modelData[0] : line.r[modelData[1]]
                font.pixelSize: line.size
                color: line.dim
            }
        }
        Repeater {
            model: full.goalsShown ? [[i18nc("@title:column goals scored, max 3 letters", "GF"), "scored"],
                                         [i18nc("@title:column goals against, max 3 letters", "GA"), "against"]] : []
            Cell {
                required property var modelData
                size: 3
                text: line.title ? modelData[0] : line.r[modelData[1]]
                font.pixelSize: line.size
                color: line.dim
            }
        }
        Cell {
            visible: full.differenceShown
            size: 3
            text: line.title ? i18nc("@title:column goal difference, max 3 letters", "GD") : Standings.signed(line.r.difference)
            font.pixelSize: line.size
            color: line.dim
        }
        Cell {
            size: 3
            Layout.rightMargin: full.u * 0.3
            text: line.title ? i18nc("@title:column points, max 3 letters", "PTS") : line.r.points
            font.pixelSize: line.size
            font.bold: !line.title
            color: line.followed ? full.host.accent : line.ink
        }
    }

    component Arrow: Text {
        id: arrow
        property int step
        text: step < 0 ? "◀" : "▶"
        textFormat: Text.PlainText
        font.pixelSize: full.textSize
        color: full.host.accent
        opacity: arrowHover.hovered ? 1 : 0.6
        HoverHandler { id: arrowHover; cursorShape: Qt.PointingHandCursor }
        TapHandler {
            margin: full.u * 0.4
            onTapped: full.standings.turn(arrow.step)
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
            }
            Text {
                visible: !full.offline && !full.tableShown
                Layout.fillWidth: true
                Layout.fillHeight: true
                text: i18n("CONNECTING…")
                textFormat: Text.PlainText
                font.family: full.host.fontFamily
                font.pixelSize: full.u * 1.35
                color: full.host.accent
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }

            // ---- which group ----
            RowLayout {
                visible: full.tableShown && full.titlesShown && full.standings.groupName !== ""
                Layout.fillWidth: true
                spacing: full.u * 0.6
                Arrow { step: -1 }
                Text {
                    Layout.fillWidth: true
                    text: full.standings.groupName.toUpperCase()
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
                    font.family: full.host.fontFamily
                    font.pixelSize: full.textSize
                    color: full.host.primary
                }
                Arrow { step: 1 }
            }

            // ---- table ----
            Line {
                visible: full.tableShown && full.titlesShown
                Layout.fillWidth: true
            }
            Item {
                id: area
                visible: full.tableShown
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                Column {
                    width: parent.width
                    Repeater {
                        // A number, so that rows are updated instead of rebuilt
                        model: full.visibleRows.length
                        Item {
                            id: row
                            required property int index
                            readonly property var r: full.visibleRows[index] ?? null
                            readonly property bool followed: r !== null && r.id === full.standings.team
                            // The followed team, from further down than there's room for
                            readonly property bool apart: index > 0 && followed
                                                          && r.rank > (full.visibleRows[index - 1]?.rank ?? 0) + 1
                            width: area.width
                            height: full.rowHeight

                            Rectangle {
                                anchors.fill: parent
                                visible: row.followed
                                color: full.host.withAlpha(full.host.accent, 0.14)
                            }
                            Rectangle {
                                width: parent.width
                                height: row.apart ? 2 : 1
                                color: row.apart ? full.host.withAlpha(full.host.accent, 0.8)
                                                 : full.host.withAlpha(full.host.primary, 0.15)
                            }
                            Rectangle {
                                visible: full.standings.showZones
                                y: 2
                                width: Math.max(2, Math.round(full.u * 0.2))
                                height: parent.height - 3
                                color: full.zoneColor(row.r?.zone ?? "")
                            }
                            Line {
                                visible: row.r !== null
                                anchors.fill: parent
                                r: row.r
                            }
                        }
                    }
                }
            }
        }
    }
}
