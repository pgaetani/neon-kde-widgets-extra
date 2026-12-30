// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "uptime.js" as Uptime

PlasmoidItem {
    id: root

    readonly property var cfg: Plasmoid.configuration

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground | PlasmaCore.Types.ConfigurableBackground
    preferredRepresentation: neon.inPanel ? compactRepresentation : fullRepresentation
    compactRepresentation: UptimePanel { host: neon; monitor: shownServices }
    fullRepresentation: UptimeView { host: neon; monitor: shownServices }
    toolTipMainText: Plasmoid.title
    toolTipSubText: neon.offlineText ? "NO SIGNAL // " + neon.offlineText
                    : shownServices.list.map(s => s.name + "  " + shownServices.stateText(s)).join("\n")
    toolTipTextFormat: Text.PlainText

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Check Now")
            icon.name: "view-refresh"
            onTriggered: source.refresh()
        }
    ]

    // What the views need besides the appearance settings in NeonCore
    QtObject {
        id: shownServices
        readonly property var wanted: Uptime.parseAll(root.cfg.services)
        // Each service with its result: { name, kind, host, target, up, error, ms, since, checked,
        // uptime, bars }. "up" is undefined before the first check, and null if it's unknown.
        readonly property var list: {
            const all = wanted.map(w => Object.assign({ bars: [] }, source.services[w.target], w));
            return root.cfg.downFirst ? all.filter(s => s.up === false).concat(all.filter(s => s.up !== false)) : all;
        }
        readonly property var down: list.filter(s => s.up === false)
        readonly property int upCount: list.filter(s => s.up === true).length
        readonly property bool checkedAny: list.some(s => s.up !== undefined)
        readonly property bool noNetwork: list.some(s => s.error === "NO_NETWORK")
        readonly property double checkedAt: Math.max(0, ...list.map(s => s.checked ?? 0))

        readonly property double firstBar: source.firstBar
        readonly property int barSeconds: source.barSeconds
        readonly property string period: root.cfg.period
        readonly property color upColor: root.cfg.upColor

        // Unix time, for the ages on screen
        property double now: Date.now() / 1000
        function ago(time) { return Uptime.duration(now - time) + " AGO"; }
        function stateText(s) {
            return s.up === undefined ? "CHECKING…" : s.up === null ? s.error
                 : s.up ? "UP" + (s.ms === null ? "" : "  " + Uptime.responseTime(s.ms)) : "DOWN  " + s.error;
        }
    }
    Timer {
        interval: 1000
        repeat: true
        running: neon.fullShown
        triggeredOnStart: true
        onTriggered: shownServices.now = Date.now() / 1000
    }

    NeonCore {
        id: neon
        widget: root
        title: "NET.UPTIME"
        // A failure only takes over when there are no results to show
        offlineText: shownServices.wanted.length === 0 ? "NOT CONFIGURED" : shownServices.checkedAny ? "" : source.problem
        statusText: offlineText ? "" : !shownServices.checkedAny ? "CHECKING…"
                    : source.problem ? source.problem
                    : shownServices.noNetwork ? "NO NETWORK"
                    : !source.historyWorks ? "HISTORY NOT SAVED"
                    : shownServices.down.length > 0 ? shownServices.down.length + " DOWN"
                    : shownServices.upCount + "/" + shownServices.list.length + " UP"
    }

    UptimeSource {
        id: source
        targets: shownServices.wanted.map(w => w.target)
        period: Uptime.PERIODS.includes(root.cfg.period) ? root.cfg.period : "24h"
        patience: root.cfg.timeout
        anyCertificate: root.cfg.anyCertificate
        interval: neon.updateInterval
    }
}
