// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "fit.js" as Fit

// Desktop / popup view: shows the host's metrics in the layout that best fits the size.
Item {
    id: full

    required property var host           // the NeonCore

    // ---- views ----
    // The widget picks how to show the metrics from its size. Metrics are never
    // dropped, except charts, which need the room (they're what the user chose); only their presentation changes:
    //   graphs - full rows with history graphs, and charts
    //   full   - full rows, graphs hidden
    //   dense  - one line per metric, no detail text
    //   tiny   - values only, no header
    // Each of the first three is tried with 1-3 columns (whichever gives the
    // largest text); the first that stays readable wins. Wide widgets therefore
    // get columns, short ones get dense rows, very small ones get tiny.
    readonly property real gu: Kirigami.Units.gridUnit

    // Font line height per pixel of font size, to turn font sizes into heights
    FontMetrics {
        id: fm
        font.family: full.host.fontFamily
        font.bold: true
        font.pixelSize: 100
    }
    readonly property real lineF: Math.max(1, fm.height / 100)
    readonly property real charF: Math.max(0.4, fm.averageCharacterWidth / 100)

    // Heights and widths in units of u
    readonly property real chromeU: (0.4 + 0.5 + 0.9) * 2         // frame + effect padding + margins
    readonly property real gapU: 0.55                                // between rows
    readonly property real denseGapU: 0.3
    // (constants checked against measured layouts)
    readonly property real headerU: full.host.headerEnabled ? 0.85 * lineF + 1.15 : 0   // header, divider, gaps
    readonly property real rowU: 1.35 * lineF + 0.95                 // value line + gap + bar
    readonly property real graphU: 2.1 - 0.15
    readonly property real flatU: 1.35 * lineF                       // row without a bar
    readonly property real flatSubU: 1.45 * lineF + 0.1              // the same with text below the label
    readonly property real chartU: 0.7 * lineF + 0.2 + 4.2
    readonly property real denseU: Math.max(1.05 * lineF, 0.8)
    readonly property real colGapU: 1.4                              // between columns (incl. divider)
    // Rows without a bar can need more, as their label and value are fixed sizes: then
    // everything gets smaller together. (from the sizes in FlatRow)
    function rowWidthU(key) {
        const info = full.host.metricInfoFor(key);
        if (info.kind !== "number")
            return 0;
        const chars = info.chars || 5;
        const value = full.host.numberStyle === 1 ? chars * 0.95 : chars * 1.35 * charF + (full.host.numberStyle === 2 ? 1.5 : 0);
        return 3.3 + info.label.length * (0.85 * charF + 0.06) + value + (info.trendChars || 0) * 0.78 * 0.75 * charF;
    }
    function colWidthU(mode, keys) {
        return mode === "dense" ? 15 : Math.min(24, Math.max(18.4, ...keys.map(rowWidthU)));
    }
    // Smallest scale that stays readable; below it the next, more compact view is used
    readonly property real minU: gu * 0.75

    // Split item heights into `cols` consecutive columns with the lowest tallest column.
    function bestSplit(h, cols) {
        const n = h.length;
        const sum = (a, b) => { let t = 0; for (let i = a; i < b; i++) t += h[i]; return t; };
        let best = null;
        const tryBounds = bounds => {
            let tallest = 0;
            for (let i = 0; i + 1 < bounds.length; i++)
                tallest = Math.max(tallest, sum(bounds[i], bounds[i + 1]));
            if (!best || tallest < best.tallest)
                best = { bounds: bounds, tallest: tallest };
        };
        if (cols <= 1 || n <= 1)
            tryBounds([0, n]);
        else if (cols === 2 || n === 2)
            for (let a = 1; a < n; a++) tryBounds([0, a, n]);
        else
            for (let a = 1; a < n - 1; a++)
                for (let b = a + 1; b < n; b++) tryBounds([0, a, b, n]);
        return best;
    }

    // Charts are only shown in the graphs view
    function keysFor(mode, graphKeys) {
        return full.host.metricKeys.filter(k => !full.host.isChart(k) || (mode === "graphs" && graphKeys.includes(k)));
    }
    function itemU(key, mode, graphKeys) {
        if (mode === "dense")
            return denseU;
        const kind = full.host.kindOf(key);
        return kind === "chart" ? chartU
             : (kind === "bar" ? rowU : full.host.metricInfoFor(key).hasSub ? flatSubU : flatU)
               + (mode === "graphs" && graphKeys.includes(key) ? graphU + gapU : 0);
    }

    // Scale and column layout for one view, or null if it can't apply
    function layoutFor(mode, cols, W, H, graphKeys) {
        const keys = keysFor(mode, graphKeys);
        const n = keys.length;
        if (cols > n)
            return null;
        const gap = mode === "dense" ? denseGapU : gapU;
        const h = keys.map(k => itemU(k, mode, graphKeys) + gap);
        const split = bestSplit(h, cols);
        // + gapU: the filler item at the bottom adds one more gap; * 1.02: safety margin
        const neededU = (chromeU + headerU + split.tallest - gap + gapU) * 1.02;
        const widthU = chromeU + cols * colWidthU(mode, keys) + (cols - 1) * colGapU;
        return { mode: mode, cols: cols, keys: keys, bounds: split.bounds, neededU: neededU, widthU: widthU, graphKeys: graphKeys || [],
                 u: Math.min(W / widthU, H / neededU) };
    }

    function graphKeysOf(keys) { return keys.filter(k => full.host.hasGraph(k) || full.host.isChart(k)); }

    readonly property var plan: {
        const all = full.host.metricKeys;
        const W = width, H = height;
        if (all.length === 0)
            return { mode: "full", cols: 1, columns: [], u: Math.max(4, Math.min(W / 22, H / 10)) };

        let best = null;
        if (W >= gu * 11 && H >= gu * 5) {
            const bestOf = (mode, graphKeys) => {
                let choice = null;
                for (let c = 1; c <= 3; c++) {
                    const l = layoutFor(mode, c, W, H, graphKeys);
                    if (l && (!choice || l.u > choice.u))
                        choice = l;
                }
                return choice && choice.u >= minU ? choice : null;
            };
            // Drop graphs from the bottom of the order until the rest fit
            const graphKeys = graphKeysOf(all);
            for (let g = graphKeys.length; g > 0 && !best; g--)
                best = bestOf("graphs", graphKeys.slice(0, g));
            best = best || bestOf("full") || bestOf("dense");
        }
        const keys = keysFor("tiny");
        const n = keys.length;
        if (!best && n === 0)                         // only charts: squeeze them in
            best = layoutFor("graphs", 1, W, H, all);
        if (!best) {
            // tiny: values only, in 1-3 columns (u = value font size)
            // cell = label (0.75 size) + gap + value + column gap. Uses the widest
            // possible value per metric type (not the live text), so the layout
            // doesn't shift as values change.
            const infos = keys.map(k => full.host.metricInfoFor(k));
            const labelChars = Math.max(5, ...infos.map(i => i.short.length));
            const valueChars = Math.max(...infos.map(i => i.chars || 5));
            const cellW = (labelChars * 0.75 + valueChars) * charF + 0.3 + 0.8;
            const rowH = lineF + 0.25, chromeT = (0.4 + 0.25 + 0.4) * 2;
            for (let c = 1; c <= Math.min(3, n); c++) {
                const rows = Math.ceil(n / c);
                const u = Math.min(W / (chromeT + c * cellW), H / (chromeT + rows * rowH));
                if (!best || u > best.u)
                    best = { mode: "tiny", cols: c, u: u, keys: keys, bounds: [0, n] };
            }
        }
        best.u = Math.max(3, best.u);
        best.columns = [];
        for (let i = 0; i + 1 < best.bounds.length; i++)
            best.columns.push(best.keys.slice(best.bounds[i], best.bounds[i + 1]));
        return best;
    }

    readonly property string mode: plan.mode
    readonly property real u: plan.u
    readonly property bool offline: host.offlineText !== ""
    readonly property bool tiny: mode === "tiny"
    readonly property real pad: u * (tiny ? 0.4 : 0.9)
    // Sizes are planned to fit, so text has no fixed minimum here
    readonly property real minText: 0
    function textSize(k) { return u * k; }

    // One fit for the details of all rows, see uniformRows in NeonCore
    property var sharedFit: null
    readonly property var rowFits: ({})  // key -> FlatRow.fits
    function reportFit(key, fits) {
        rowFits[key] = fits;
        Qt.callLater(shareFit);          // once for all rows, after they're laid out
    }
    function shareFit() {
        const fits = host.uniformRows ? host.metricKeys.map(k => rowFits[k]).filter(f => f) : [];
        sharedFit = fits.length > 0 ? Fit.best(fits) : null;
    }

    // A new widget (or the panel popup) starts at 20 grid units wide, tall enough
    // for the full view with graphs in one column.
    Layout.preferredWidth: gu * 20
    Layout.preferredHeight: {
        const l = layoutFor("graphs", 1, gu * 20, 1e6, graphKeysOf(full.host.metricKeys));
        return l ? Math.ceil(l.neededU * gu * 20 / l.widthU) : gu * 10;
    }
    Layout.minimumWidth: gu * 7
    Layout.minimumHeight: gu * 3.5

    NeonFrame {
        anchors.fill: parent
        host: full.host
        u: full.u
        contentMargin: full.u * (full.tiny ? 0.25 : 0.5)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: full.pad
            spacing: full.u * 0.55

            NeonHeader {
                visible: !full.tiny && full.host.headerEnabled
                host: full.host
                u: full.u
            }

            // ---- no data ----
            NeonNoSignal {
                visible: full.offline
                host: full.host
                maxU: full.gu * 1.5
            }

            // ---- graphs / full / dense views: 1-3 columns of metrics ----
            RowLayout {
                visible: !full.offline && !full.tiny && full.host.metricKeys.length > 0
                Layout.fillWidth: true
                spacing: full.u * 0.7

                Repeater {
                    model: full.tiny ? [] : full.plan.columns
                    RowLayout {
                        id: column
                        required property var modelData     // metric keys in this column
                        required property int index
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1             // equal column widths
                        Layout.alignment: Qt.AlignTop
                        spacing: full.u * 0.7

                        Rectangle {
                            visible: column.index > 0
                            Layout.fillHeight: true
                            Layout.preferredWidth: 1
                            color: full.host.withAlpha(full.host.primary, 0.25)
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignTop
                            spacing: full.mode === "dense" ? full.u * full.denseGapU : full.u * full.gapU

                            Repeater {
                                model: column.modelData
                                ColumnLayout {
                                    id: block
                                    required property string modelData   // metric key
                                    readonly property string kind: full.host.kindOf(modelData)
                                    readonly property var m: full.host.metricData[modelData] || full.host.emptyMetric
                                    Layout.fillWidth: true
                                    spacing: full.u * full.gapU

                                    MetricRow {
                                        visible: full.mode !== "dense" && block.kind === "bar"
                                        label: block.m.label
                                        detailText: block.m.detail
                                        valueText: block.m.value
                                        fraction: block.m.fraction
                                        warn: block.m.warn
                                        crit: block.m.crit
                                        blink: full.host.blink
                                        u: full.u; minText: full.minText
                                        barStyle: full.host.barStyle
                                        primary: full.host.primary; warning: full.host.warning; critical: full.host.critical; fontFamily: full.host.fontFamily
                                    }
                                    FlatRow {
                                        id: flatRow
                                        onFitsChanged: if (visible) full.reportFit(block.modelData, flatRow.fits)
                                        onVisibleChanged: if (visible) full.reportFit(block.modelData, flatRow.fits)
                                        sharedFit: full.sharedFit
                                        visible: full.mode !== "dense" && (block.kind === "number" || block.kind === "switch")
                                        label: block.m.label
                                        subText: block.m.sub
                                        trendText: block.m.trend
                                        trendColor: block.m.trendColor
                                        details: block.m.details
                                        valueText: block.m.value
                                        valueColor: block.m.valueColor
                                        digits: block.m.digits
                                        options: block.m.options
                                        warn: block.m.warn
                                        crit: block.m.crit
                                        blink: full.host.blink
                                        u: full.u
                                        style: full.host.numberStyle
                                        primary: full.host.primary; warning: full.host.warning; critical: full.host.critical; fontFamily: full.host.fontFamily
                                    }
                                    Loader {
                                        active: block.kind === "chart"
                                        visible: active
                                        Layout.fillWidth: true
                                        sourceComponent: TimelineGraph {
                                            points: block.m.chart?.points ?? []
                                            slot: block.m.chart?.slot ?? 1800
                                            hours: block.m.chart?.hours ?? 24
                                            lineTitle: block.m.chart?.lineTitle ?? ""
                                            barTitle: block.m.chart?.barTitle ?? ""
                                            u: full.u
                                            primary: full.host.primary; accent: full.host.accent; fontFamily: full.host.fontFamily
                                        }
                                    }
                                    HistoryGraph {
                                        visible: full.mode === "graphs" && full.plan.graphKeys.includes(block.modelData)
                                                 && !!block.m.graph
                                        samples: block.m.graph ? block.m.graph.samples : full.host.noSamples
                                        length: block.m.graph ? block.m.graph.length : full.host.historyLength
                                        minValue: block.m.graph ? block.m.graph.min : 0
                                        maxValue: block.m.graph ? block.m.graph.max : 100
                                        warnAt: block.m.graph ? block.m.graph.warnAt : NaN
                                        critAt: block.m.graph ? block.m.graph.critAt : NaN
                                        u: full.u
                                        primary: full.host.primary; warning: full.host.warning; critical: full.host.critical
                                    }
                                    DenseRow {
                                        visible: full.mode === "dense"
                                        label: block.m.short
                                        valueText: block.m.value
                                        valueColor: block.m.valueColor
                                        trendText: block.m.trend
                                        trendColor: block.m.trendColor
                                        hasTrend: (full.host.metricInfoFor(block.modelData).trendChars || 0) > 0
                                        fraction: block.m.fraction
                                        hasBar: block.kind === "bar"
                                        warn: block.m.warn
                                        crit: block.m.crit
                                        blink: full.host.blink
                                        u: full.u
                                        barStyle: full.host.barStyle
                                        primary: full.host.primary; warning: full.host.warning; critical: full.host.critical; fontFamily: full.host.fontFamily
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ---- tiny view: values only ----
            GridLayout {
                visible: !full.offline && full.tiny
                Layout.alignment: Qt.AlignCenter
                Layout.fillHeight: true
                columns: full.plan.cols
                columnSpacing: full.u * 0.8
                rowSpacing: full.u * 0.25

                Repeater {
                    model: full.tiny ? full.plan.keys : []
                    CompactStat {
                        required property string modelData
                        readonly property var m: full.host.metricData[modelData] || full.host.emptyMetric
                        label: m.short
                        valueText: m.value
                        valueColor: m.valueColor
                        warn: m.warn
                        crit: m.crit
                        primary: full.host.primary; accent: full.host.accent; warning: full.host.warning; critical: full.host.critical
                        fontFamily: full.host.fontFamily
                        pixelSize: full.u
                    }
                }
            }

            // ---- nothing selected ----
            Text {
                visible: !full.offline && full.host.metricKeys.length === 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                text: i18n("NOTHING SELECTED") + "\n// " + i18n("CONFIGURE WIDGET")
                textFormat: Text.PlainText
                font.family: full.host.fontFamily
                font.pixelSize: full.textSize(0.9)
                color: full.host.accent
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap
            }

            // Absorb extra height so rows stay packed at the top
            Item { Layout.fillHeight: true; visible: !full.offline && !full.tiny }
        }
    }
}
