// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "metrics.js" as Metrics

PlasmoidItem {
    id: root

    readonly property var cfg: Plasmoid.configuration

    // ---------- views (from shared/ui) ----------
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground | PlasmaCore.Types.ConfigurableBackground
    preferredRepresentation: neon.inPanel ? compactRepresentation : fullRepresentation
    compactRepresentation: NeonPanelView { host: neon }
    fullRepresentation: NeonMetricView { host: neon }
    toolTipMainText: Plasmoid.title
    toolTipSubText: neon.summary
    toolTipTextFormat: Text.PlainText

    // ---------- metrics ----------
    // EXAMPLE metrics: replace everything below with your own.
    // NeonCore.qml documents what a reading can contain.
    NeonCore {
        id: neon
        widget: root
        title: "@HEADER@"
        metricInfo: Metrics.list
        shown: ({ cpu: root.cfg.showCpu, procs: root.cfg.showProcs })
        graphed: ({ cpu: root.cfg.showCpuGraph, procs: root.cfg.showProcsGraph })
        readMetrics: () => ({
            cpu: {
                value: neon.pct(cpu.value), detail: cpu.problem, number: cpu.value,
                warnAt: root.cfg.cpuWarn, critAt: root.cfg.cpuCrit
            },
            procs: {
                value: isNaN(root.procs) ? "--" : String(root.procs),
                detail: root.procsError || "PEAK " + root.procsPeak,
                number: root.procs, max: neon.niceCeil(Math.max(100, root.procsPeak))
            }
        })
    }

    // A value from KDE's sensors
    SensorSource {
        id: cpu
        sensorId: "cpu/all/usage"
        active: root.cfg.showCpu
        interval: neon.updateInterval
    }

    // A value from a command
    property real procs: NaN
    property real procsPeak: 0
    property string procsError: ""
    CommandSource {
        command: "ps -e --no-headers | wc -l"
        active: root.cfg.showProcs
        interval: neon.updateInterval
        onFinished: (stdout, exitCode) => {
            const n = parseInt(stdout);
            root.procsError = exitCode !== 0 || isNaN(n) ? "NO DATA" : "";
            root.procs = root.procsError ? NaN : n;
            if (n > root.procsPeak)
                root.procsPeak = n;
            neon.refresh();
        }
    }
}
