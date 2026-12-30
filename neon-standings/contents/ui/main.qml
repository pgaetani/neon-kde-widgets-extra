// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "leagues.js" as Leagues
import "standings.js" as Standings

PlasmoidItem {
    id: root

    readonly property var cfg: Plasmoid.configuration

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground | PlasmaCore.Types.ConfigurableBackground
    preferredRepresentation: neon.inPanel ? compactRepresentation : fullRepresentation
    compactRepresentation: StandingsPanel { host: neon; standings: shownTable }
    fullRepresentation: StandingsView { host: neon; standings: shownTable }
    toolTipMainText: neon.title
    toolTipSubText: neon.offlineText ? neon.noSignal
                    : Standings.visibleRows(shownTable.rows, shownTable.team, 5).map(shownTable.describe).join("\n")
    toolTipTextFormat: Text.PlainText

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Refresh Standings")
            icon.name: "view-refresh"
            onTriggered: source.poll()
        }
    ]

    // What the views need besides the appearance settings in NeonCore
    QtObject {
        id: shownTable
        readonly property string team: root.cfg.team
        readonly property var groups: source.table?.groups ?? []
        // Groups away from the usual one, by the arrows in the view. Not saved.
        property int turned: 0
        readonly property int groupIndex: groups.length === 0 ? 0
            : (Standings.groupIndex(groups, root.cfg.group, team) + turned) % groups.length
        readonly property string groupName: groups.length > 1 ? groups[groupIndex].name : ""
        readonly property var rows: groups[groupIndex]?.rows ?? []
        // For the panel: the team's own row, whichever group is on screen
        readonly property var teamRow: groups.map(g => g.rows.find(r => r.id === team)).find(r => r) ?? null

        readonly property bool showResults: root.cfg.showResults
        readonly property bool showGoals: root.cfg.showGoals
        readonly property bool showDifference: root.cfg.showDifference
        readonly property bool showZones: root.cfg.showZones
        readonly property color zoneColor: root.cfg.zoneColor

        function turn(step) { turned = (turned + step + groups.length) % groups.length; }
        function describe(row) { return row.rank + ". " + row.name + "  " + row.points; }
    }
    Connections {
        target: root.cfg
        function onLeagueChanged() { shownTable.turned = 0; }
        function onGroupChanged() { shownTable.turned = 0; }
        function onTeamChanged() { shownTable.turned = 0; }
    }

    NeonCore {
        id: neon
        widget: root
        title: "SPT.STANDINGS // " + (Leagues.nameOf(root.cfg.league) || root.cfg.league).toUpperCase()
        // A failure only takes over once there's no table left to show
        offlineText: source.table ? "" : say(source.error)
        statusText: offlineText ? i18n("OFFLINE") : !source.table ? i18n("CONNECTING…")
                    : source.error ? i18nc("old data", "STALE") + " // " + Qt.formatTime(new Date(source.updatedAt), "HH:mm")
                    : source.table.season
    }

    StandingsSource {
        id: source
        league: root.cfg.league
        interval: neon.updateInterval
    }
}
