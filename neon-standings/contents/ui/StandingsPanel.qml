// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Panel view: place and points of the followed team, or of the leader. Click opens the table.
MouseArea {
    id: compact

    required property var host           // the NeonCore
    required property var standings
    readonly property bool vertical: host.vertical
    readonly property real pixelSize: vertical ? width * 0.2 : height * 0.42
    readonly property var row: standings.teamRow ?? standings.rows[0] ?? null
    readonly property bool offline: host.offlineText !== ""

    Layout.minimumWidth: vertical ? 0 : grid.implicitWidth + Kirigami.Units.smallSpacing * 2
    Layout.minimumHeight: vertical ? grid.implicitHeight + Kirigami.Units.smallSpacing * 2 : 0
    onClicked: host.togglePopup()

    component Stat: CompactStat {
        primary: compact.host.primary; accent: compact.host.accent; warning: compact.host.warning
        fontFamily: compact.host.fontFamily; pixelSize: compact.pixelSize
    }

    GridLayout {
        id: grid
        anchors.centerIn: parent
        flow: compact.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
        rows: compact.vertical ? -1 : 1
        columns: compact.vertical ? 1 : -1
        columnSpacing: compact.pixelSize * 0.6
        rowSpacing: compact.pixelSize * 0.2

        Stat {
            label: compact.row?.code ?? "TBL"
            valueText: compact.offline ? "NO SIGNAL" : compact.row ? "#" + compact.row.rank : "…"
            warn: compact.offline
            // "NO SIGNAL" is too wide for a vertical panel at the normal size
            pixelSize: compact.vertical && compact.offline ? compact.pixelSize * 0.6 : compact.pixelSize
        }
        Stat {
            visible: compact.row !== null
            label: "PTS"
            valueText: compact.row?.points ?? ""
        }
    }
}
