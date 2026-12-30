// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "pairs.js" as Pairs

PlasmoidItem {
    id: root

    readonly property var cfg: Plasmoid.configuration
    readonly property var pairs: Pairs.parseAll(cfg.pairs)

    // ---------- views (from shared/ui) ----------
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground | PlasmaCore.Types.ConfigurableBackground
    preferredRepresentation: neon.inPanel ? compactRepresentation : fullRepresentation
    compactRepresentation: NeonPanelView { host: neon }
    fullRepresentation: NeonMetricView { host: neon }
    toolTipMainText: Plasmoid.title
    toolTipSubText: neon.summary
    toolTipTextFormat: Text.PlainText

    // ---------- metrics ----------
    function changeText(series) {
        const last = series[series.length - 1];
        const before = cfg.changeOver === 1 ? series[0] : series[series.length - 2] ?? last;
        const percent = (last / before - 1) * 100;
        const size = Math.abs(percent).toFixed(2);
        const text = (size === "0.00" ? "=" : percent > 0 ? "▲" : "▼") + " " + size + "%";
        return [text + " " + (cfg.changeOver === 1 ? cfg.graphDays : 1) + "D", text];    // the longest that fits is shown
    }

    function readMetrics() {
        const readings = {};
        for (const pair of pairs) {
            const series = source.rates[pair.key];
            if (!series) {
                readings[pair.key] = { detail: neon.say(source.errors[pair.key]) || i18n("CONNECTING…") };
                continue;
            }
            const rate = series[series.length - 1];
            // Scaled to the period's own range: from 0, every rate would be a flat line
            const low = Math.min(...series), high = Math.max(...series);
            const margin = Math.max((high - low) * 0.12, high * 0.0005);
            readings[pair.key] = {
                value: Pairs.format(rate), detail: changeText(series),
                number: rate, samples: series, min: low - margin, max: high + margin
            };
        }
        return readings;
    }

    // One reason for all pairs, or "" as long as there's something to show
    readonly property string problem: {
        const reasons = pairs.map(p => source.rates[p.key] ? "" : source.errors[p.key] ?? "");
        return reasons.length > 0 && reasons.every(r => r && r !== "UNKNOWN") ? reasons[0] : "";
    }
    readonly property bool failing: Object.values(source.errors).some(r => r !== "UNKNOWN")

    NeonCore {
        id: neon
        widget: root
        title: "FIN.FOREX"
        uniformRows: true
        offlineText: say(root.problem)
        statusText: {
            if (root.failing)
                return i18n("OFFLINE");
            if (Object.keys(source.rates).length === 0)
                return root.pairs.length === 0 || Object.keys(source.errors).length > 0 ? "" : i18n("CONNECTING…");
            return root.cfg.showGraph ? i18n("DAILY") + " // " + root.cfg.graphDays + "D" : i18n("DAILY");
        }
        metricInfo: root.pairs.map(p => ({ key: p.key, name: p.key, label: p.key, short: p.key,
                                           chars: 7, kind: "number", panel: true }))
        shown: Pairs.toObject(root.pairs.map(p => [p.key, true]))
        graphed: Pairs.toObject(root.pairs.map(p => [p.key, root.cfg.showGraph]))
        readMetrics: root.readMetrics
    }
    Connections {
        target: root.cfg
        function onChangeOverChanged() { neon.refresh(); }
    }

    RateSource {
        id: source
        pairs: root.pairs
        days: root.cfg.graphDays
        interval: neon.updateInterval
        onUpdated: neon.refresh()
    }
}
