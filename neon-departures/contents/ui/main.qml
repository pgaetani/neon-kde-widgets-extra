// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "board.js" as Board

PlasmoidItem {
    id: root

    readonly property var cfg: Plasmoid.configuration

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground | PlasmaCore.Types.ConfigurableBackground
    preferredRepresentation: neon.inPanel ? compactRepresentation : fullRepresentation
    compactRepresentation: BoardPanel { host: neon; board: departures }
    fullRepresentation: BoardView { host: neon; board: departures }
    toolTipMainText: Plasmoid.title
    toolTipSubText: neon.offlineText ? neon.noSignal
                    : departures.rows.slice(0, 5).map(departures.describe).join("\n")
    toolTipTextFormat: Text.PlainText

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Refresh Departures")
            icon.name: "view-refresh"
            enabled: departures.stops.length > 0
            onTriggered: source.poll()
        }
    ]

    // What the views need besides the appearance settings in NeonCore
    QtObject {
        id: departures
        readonly property var stops: Board.parseStops(root.cfg.stops)
        property double now: Date.now()
        readonly property var rows: Board.upcoming(stops, source.boards, now, root.cfg.showCancelled)
        readonly property bool waiting: stops.length > 0 && Object.keys(source.boards).length === 0
        // Only useful when departures can be from different places
        readonly property bool showPlace: root.cfg.showPlace && (stops.length > 1 || stops.some(s => s.radius > 0))
        readonly property bool showCountdown: root.cfg.showCountdown
        readonly property int panelCount: root.cfg.panelCount
        readonly property string failures: stops.filter(s => source.errors[Board.query(s)])
            .map(s => "// " + s.name + " " + neon.say(source.errors[Board.query(s)])).join("  ")

        function clock(time) { return Qt.formatTime(new Date(time), "HH:mm"); }
        function describe(d) {
            return [clock(d.planned), d.cancelled ? i18nc("a departure", "CANCELLED") : Board.delayText(d), d.line, d.to]
                .filter(t => t).join(" ");
        }
        function configure() { Plasmoid.internalAction("configure").trigger(); }
    }
    Timer {
        interval: 5000
        repeat: true
        running: true
        onTriggered: departures.now = Date.now()
    }

    NeonCore {
        id: neon
        widget: root
        title: departures.stops.length === 1 ? departures.stops[0].name.toUpperCase() : "TRV.DEPARTURES"
        // Failures only take over the board once there's nothing left to show
        offlineText: say(departures.stops.length === 0 ? "NO_STOPS"
                         : departures.rows.length === 0 ? Object.values(source.errors)[0] ?? "" : "")
        statusText: {
            if (offlineText)
                return i18n("OFFLINE");
            if (departures.waiting)
                return i18n("CONNECTING…");
            if (departures.stops.every(s => source.errors[Board.query(s)]))
                return i18nc("old data", "STALE") + " // " + departures.clock(source.updatedAt);
            return departures.failures ? i18nc("some stops don't work", "PARTIAL") : i18n("LIVE") + " // " + departures.clock(departures.now);
        }
    }

    DepartureSource {
        id: source
        stops: departures.stops
        interval: neon.updateInterval
        onBoardsChanged: departures.now = Date.now()
    }
}
