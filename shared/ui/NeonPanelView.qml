// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Panel view: the metrics marked `panel: true` in metrics.js. Click opens the full view.
MouseArea {
    id: compact

    required property var host           // the NeonCore
    readonly property bool vertical: host.vertical
    readonly property real pixelSize: vertical ? width * 0.2 : height * 0.42
    readonly property real room: vertical ? width - Kirigami.Units.smallSpacing * 2 : Infinity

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
            visible: compact.host.offlineText !== ""
            // Without the "NET." in a vertical panel, where every letter makes the text smaller
            label: compact.vertical ? compact.host.title.replace(/^\w+\./, "") : compact.host.title; valueText: i18n("NO SIGNAL")
            warn: true
            accent: compact.host.accent; warning: compact.host.warning
            fontFamily: compact.host.fontFamily; pixelSize: compact.pixelSize; room: compact.room
        }
        // Something to click when no metric is shown in the panel
        CompactStat {
            visible: compact.host.offlineText === "" && compact.host.panelKeys.length === 0
            label: "NEON"; valueText: "//"
            primary: compact.host.primary; accent: compact.host.accent
            fontFamily: compact.host.fontFamily; pixelSize: compact.pixelSize; room: compact.room
        }
        Repeater {
            model: compact.host.offlineText ? [] : compact.host.panelKeys
            CompactStat {
                required property string modelData
                readonly property var m: compact.host.metricData[modelData] || compact.host.emptyMetric
                label: m.short; valueText: m.value; valueColor: m.valueColor
                warn: m.warn; crit: m.crit
                primary: compact.host.primary; accent: compact.host.accent
                warning: compact.host.warning; critical: compact.host.critical
                fontFamily: compact.host.fontFamily; pixelSize: compact.pixelSize; room: compact.room
            }
        }
    }
}
