// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Panel view: how many services are up, and the first one that's down. Click opens the full view.
MouseArea {
    id: compact

    required property var host           // the NeonCore
    required property var monitor
    readonly property bool vertical: host.vertical
    readonly property real pixelSize: vertical ? width * 0.2 : height * 0.42
    readonly property real room: vertical ? width - Kirigami.Units.smallSpacing * 2 : Infinity
    readonly property bool offline: host.offlineText !== ""
    readonly property var firstDown: monitor.down[0] ?? null

    Layout.minimumWidth: vertical ? 0 : grid.implicitWidth + Kirigami.Units.smallSpacing * 2
    Layout.minimumHeight: vertical ? grid.implicitHeight + Kirigami.Units.smallSpacing * 2 : 0
    onClicked: host.togglePopup()
    Accessible.role: Accessible.Button
    Accessible.name: host.spokenText
    Accessible.onPressAction: host.togglePopup()

    component Stat: CompactStat {
        primary: compact.host.primary; accent: compact.host.accent
        warning: compact.host.warning; critical: compact.host.critical
        fontFamily: compact.host.fontFamily; pixelSize: compact.pixelSize; room: compact.room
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
            label: "UP"
            valueText: compact.offline ? i18n("NO SIGNAL") : !compact.monitor.checkedAny ? "…"
                       : compact.monitor.noNetwork ? "?" : compact.monitor.upCount + "/" + compact.monitor.list.length
            warn: compact.offline
            crit: !compact.offline && compact.firstDown !== null
            pixelSize: compact.pixelSize; room: compact.room
        }
        Stat {
            visible: !compact.vertical && !compact.offline && compact.firstDown !== null
            label: i18nc("a service", "DOWN")
            valueText: (compact.firstDown?.name ?? "").slice(0, 16)
                       + (compact.monitor.down.length > 1 ? " +" + (compact.monitor.down.length - 1) : "")
            crit: true
        }
    }
}
