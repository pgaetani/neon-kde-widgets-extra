// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "order.js" as Order

// Shared core of every widget: appearance settings, metric table and history.
// It's a child of main.qml's PlasmoidItem rather than its base type, because the
// Plasmoid object can't be reached when main.qml's root is a derived type.
Item {
    id: root

    visible: false

    // ---------- set by the widget ----------
    required property var widget                // the PlasmoidItem
    property string title: "SYS.EXTRA"          // header text
    property string statusText: i18n("LIVE") + " // " + (updateInterval / 1000).toFixed(updateInterval % 1000 ? 2 : 1) + "s"
    // Why there's no data at all, e.g. "OFFLINE". Replaces the metrics with a
    // "NO SIGNAL" screen; "" = show the metrics.
    property string offlineText: ""
    // Metrics the widget knows about, in default order (metrics.js)
    property var metricInfo: []
    // For lists of the same kind of thing: the details of all "number" rows get one text
    // size and the same parts, instead of each row fitting its own
    property bool uniformRows: false
    // key -> bool, from the widget's settings
    property var shown: ({})
    property var graphed: ({})
    // Returns key -> reading. Called once per tick, not bound, so sensors that
    // report one at a time don't redo the whole table each. A reading has:
    //   value          text to show
    //   detail         small text next to the label (optional). "number": can be a list of
    //                  ever shorter texts, of which the longest that fits is shown
    //   number         the raw number; NaN while there's no data
    //   min, max       scale of the bar and graph (default 0..100)
    //   warnAt, critAt alert levels (optional)
    //   warn, crit     override the alert state, e.g. when low is bad (optional)
    //   samples        the graph's points, oldest first, for sources that come with their
    //                  own history (optional; default: the numbers of the last ticks)
    // Depending on the metric's kind in metrics.js:
    //   sub            "number": small text below the label, for metrics with hasSub in
    //                  metricInfo, which reserves the room for it (optional)
    //   trend          "number": text before the detail, in trendColor (both optional).
    //                  Also shown in the dense view. trendChars in metricInfo is its
    //                  widest length, to reserve the room for it
    //   valueColor     "number": color of the value, instead of the alert state's (optional)
    //   digits         "number": the full number, for the digit cells style (optional)
    //   options        "switch": its positions, e.g. ["ON", "OFF"]; value is the active one
    //   chart          "chart": { points, slot, hours, lineTitle, barTitle }, see TimelineGraph
    property var readMetrics: () => ({})

    // ---------- settings ----------
    // For settings that widgets without metrics leave out of main.xml. Just reading a
    // missing one would add it with no value, and the settings page then fails to load.
    function optionalSetting(key, fallback) {
        return Plasmoid.configuration.keys().includes(key) ? Plasmoid.configuration[key] : fallback;
    }
    readonly property int updateInterval: Plasmoid.configuration.updateInterval

    readonly property bool holo: Plasmoid.configuration.style === 1
    readonly property int barStyle: optionalSetting("barStyle", 0)
    readonly property int numberStyle: optionalSetting("numberStyle", 0)
    readonly property bool borderEnabled: Plasmoid.configuration.showBorder
    readonly property bool headerEnabled: Plasmoid.configuration.showHeader
    readonly property bool glowEnabled: Plasmoid.configuration.glow
    readonly property real glowStrength: Plasmoid.configuration.glowStrength / 100   // 0..1
    readonly property bool scanlinesEnabled: Plasmoid.configuration.scanlines
    readonly property bool sweepEnabled: Plasmoid.configuration.scanSweep
    readonly property color primary: Plasmoid.configuration.primaryColor
    readonly property color accent: Plasmoid.configuration.accentColor
    // Warning state color: the accent color unless the user chose a separate one
    readonly property color warning: Plasmoid.configuration.warningSameAsAccent
                                     ? accent : Plasmoid.configuration.warningColor
    readonly property color critical: Plasmoid.configuration.criticalColor
    readonly property real backgroundAlpha: Plasmoid.configuration.backgroundOpacity / 100
    readonly property string fontFamily: Plasmoid.configuration.fontFamily || "monospace"

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property bool inPanel: vertical || Plasmoid.formFactor === PlasmaCore.Types.Horizontal
    // The full view is on screen: always on the desktop, only while the popup is open in a panel
    readonly property bool fullShown: !inPanel || widget.expanded

    // ---------- metrics ----------
    // Keys to show, in display order. Only changes with the settings,
    // so the views don't rebuild on every update.
    readonly property var metricKeys: Order.merge(optionalSetting("metricOrder", ""), metricInfo.map(m => m.key))
                                           .filter(k => shown[k])
    readonly property var panelKeys: metricKeys.filter(k => metricInfoFor(k).panel)
    property var metricData: ({})

    readonly property int historyLength: 60
    property var histories: ({})                 // key -> last samples, one per tick

    // One-line summary for the tooltip
    readonly property string summary: offlineText ? noSignal
                                      : metricKeys.filter(k => !isChart(k)).map(k => metricData[k]).filter(m => m)
                                                .map(m => m.short + " " + m.value).join("  ·  ")

    readonly property var emptyMetric: ({ label: "", short: "", value: "", detail: "", details: [""], fraction: NaN,
                                          warn: false, crit: false, graph: null,
                                          sub: "", trend: "", trendColor: null, valueColor: null,
                                          digits: "", options: [], chart: null })
    readonly property var noSamples: []

    // For the tooltip
    readonly property string noSignal: i18n("NO SIGNAL") + " // " + offlineText
    // For screen readers
    readonly property string spokenText: [widget.toolTipMainText, widget.toolTipSubText].filter(t => t).join("\n")

    function metricInfoFor(key) { return metricInfo.find(m => m.key === key) || { key: key, label: key, short: key }; }
    function togglePopup() { widget.expanded = !widget.expanded; }
    function kindOf(key) { return metricInfoFor(key).kind || "bar"; }
    function isChart(key) { return kindOf(key) === "chart"; }
    function hasGraph(key) { return !!graphed[key]; }

    // Rebuild the table the views read from, without recording history.
    // Call it when data arrives that shouldn't wait for the next tick.
    function refresh() { update(false); }

    function update(record) {
        const readings = readMetrics();
        const data = {};
        for (const key of metricKeys) {
            const info = metricInfoFor(key);
            const r = readings[key] || {};
            const n = r.number ?? NaN;
            const min = r.min ?? 0, max = r.max ?? 100;
            const warnAt = r.warnAt ?? NaN, critAt = r.critAt ?? NaN;
            if (record && hasGraph(key) && !r.samples && !isNaN(n))
                histories[key] = (histories[key] || []).slice(-(historyLength - 1)).concat([n]);
            data[key] = {
                label: info.label, short: info.short,
                value: r.value ?? "--", detail: [].concat(r.detail ?? "")[0], details: [].concat(r.detail ?? ""),
                fraction: (n - min) / (max - min),
                sub: r.sub ?? "", trend: r.trend ?? "", trendColor: r.trendColor ?? null,
                valueColor: r.valueColor ?? null,
                digits: r.digits ?? "", options: r.options ?? [], chart: r.chart ?? null,
                warn: r.warn ?? n >= warnAt, crit: r.crit ?? n >= critAt,
                graph: hasGraph(key) ? { samples: r.samples ?? histories[key] ?? noSamples,
                                         length: r.samples?.length ?? historyLength, min: min, max: max,
                                         warnAt: warnAt, critAt: critAt } : null
            };
        }
        metricData = data;
    }

    onMetricKeysChanged: {
        for (const key of Object.keys(histories).filter(k => !metricKeys.includes(k)))
            delete histories[key];
        refresh();
    }
    onGraphedChanged: refresh()

    Timer {
        interval: root.updateInterval
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.update(true)
    }

    // Shared blink phase for the header marker and critical values
    property bool blink: false
    Beat {
        every: 528                       // a multiple of the scan band's
        running: root.fullShown
        onTriggered: root.blink = !root.blink
    }

    // ---------- helpers ----------
    // Text on screen for the short codes that the scripts and sources use for a problem,
    // such as WRONG_PASSWORD. They're listed for translation in po/codes.js.
    function say(code) {
        const number = /^ERROR_(\d+)$/.exec(code);
        return number ? i18nc("a problem; the number is a web server's status code", "ERROR_%1", number[1])
                      : code ? i18n(code) : "";
    }
    function withAlpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }
    function pct(v) { return isNaN(v) ? "--%" : Math.round(v) + "%"; }
    function degrees(v) { return isNaN(v) ? "--°C" : Math.round(v) + "°C"; }
    function bytes(b) {
        if (isNaN(b))
            return "--";
        const units = ["B", "KiB", "MiB", "GiB", "TiB", "PiB"];
        let i = 0;
        while (b >= 1024 && i < units.length - 1) { b /= 1024; i++; }
        return b.toFixed(b >= 100 || i === 0 ? 0 : 1) + " " + units[i];
    }
    // Smallest 1, 2 or 5 x 10^n that's >= v (v > 0), for scales with no fixed maximum
    function niceCeil(v) {
        const p = Math.pow(10, Math.floor(Math.log10(v)));
        return [1, 2, 5].map(m => m * p).find(s => v <= s) ?? 10 * p;
    }
}
