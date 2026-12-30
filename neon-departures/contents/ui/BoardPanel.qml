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

// Panel view: line and minutes of the next departures. Click opens the board.
MouseArea {
    id: compact

    required property var host           // the NeonCore
    required property var board
    readonly property bool vertical: host.vertical
    readonly property real pixelSize: vertical ? width * 0.2 : height * 0.42
    readonly property real room: vertical ? width - Kirigami.Units.smallSpacing * 2 : Infinity
    readonly property var next: board.rows.filter(d => !d.cancelled).slice(0, board.panelCount)
    readonly property bool offline: host.offlineText !== ""

    Layout.minimumWidth: vertical ? 0 : grid.implicitWidth + Kirigami.Units.smallSpacing * 2
    Layout.minimumHeight: vertical ? grid.implicitHeight + Kirigami.Units.smallSpacing * 2 : 0
    onClicked: host.togglePopup()
    Accessible.role: Accessible.Button
    Accessible.name: host.spokenText
    Accessible.onPressAction: host.togglePopup()

    GridLayout {
        id: grid
        anchors.centerIn: parent
        flow: compact.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
        rows: compact.vertical ? -1 : 1
        columns: compact.vertical ? 1 : -1
        columnSpacing: compact.pixelSize * 0.8
        rowSpacing: compact.pixelSize * 0.2

        CompactStat {
            visible: compact.next.length === 0
            label: "DEP"
            valueText: compact.offline ? i18n("NO SIGNAL") : compact.board.waiting ? "…" : "--"
            warn: compact.offline
            primary: compact.host.primary; accent: compact.host.accent; warning: compact.host.warning
            fontFamily: compact.host.fontFamily
            pixelSize: compact.pixelSize; room: compact.room
        }
        Repeater {
            model: compact.next.length
            CompactStat {
                required property int index
                readonly property var d: compact.next[index] ?? null
                label: d?.line ?? ""
                valueText: d ? Board.countdown(d.minutes) || i18nc("a departure, max 5 letters", "NOW") : ""
                warn: d?.hurry ?? false
                primary: compact.host.primary; accent: compact.host.accent; warning: compact.host.warning
                fontFamily: compact.host.fontFamily; pixelSize: compact.pixelSize; room: compact.room
            }
        }
    }
}
