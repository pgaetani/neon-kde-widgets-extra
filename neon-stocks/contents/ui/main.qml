// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "stocks.js" as Stocks

PlasmoidItem {
    id: root

    readonly property var cfg: Plasmoid.configuration
    readonly property var stocks: Stocks.parseAll(cfg.stocks)
    readonly property string rangeTag: Stocks.rangeOf(cfg.range).tag

    // ---------- views (from shared/ui) ----------
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground | PlasmaCore.Types.ConfigurableBackground
    preferredRepresentation: neon.inPanel ? compactRepresentation : fullRepresentation
    compactRepresentation: NeonPanelView { host: neon }
    fullRepresentation: NeonMetricView { host: neon }
    toolTipMainText: Plasmoid.title
    toolTipSubText: neon.summary
    toolTipTextFormat: Text.PlainText

    // ---------- metrics ----------
    function changeText(percent) {
        if (isNaN(percent))
            return "";
        const size = Math.abs(percent).toFixed(2);
        return (size === "0.00" ? "=" : percent > 0 ? "▲" : "▼") + " " + size + "%";
    }
    // The rising or falling color, or null for neither
    function trendColor(difference) {
        return difference > 0 ? cfg.risingColor : difference < 0 ? cfg.fallingColor : null;
    }

    function readMetrics() {
        const readings = {};
        for (const { symbol, breakEven } of stocks) {
            const quote = source.quotes[symbol];
            if (!quote) {
                readings[symbol] = { detail: neon.say(source.errors[symbol]) || i18n("CONNECTING…") };
                continue;
            }
            const currency = cfg.showCurrency ? quote.currency : "";
            const change = cfg.changeOver === 1 ? quote.rangeChange : quote.dayChange;
            // Scaled to the period's own range: from 0, every price would be a flat line
            const low = Math.min(quote.price, ...quote.samples), high = Math.max(quote.price, ...quote.samples);
            const margin = Math.max((high - low) * 0.12, high * 0.0005);
            readings[symbol] = {
                value: Stocks.format(quote.price, quote.decimals),
                sub: cfg.showExchange ? quote.exchange : "",
                trend: changeText(change),
                trendColor: cfg.colorChange ? trendColor(Number(change.toFixed(2))) : null,
                // Without room for both, the currency matters most
                detail: [[isNaN(change) ? "" : cfg.changeOver === 1 ? rangeTag : "1D", currency].filter(t => t).join(" "),
                         currency, ""],
                valueColor: cfg.colorBreakEven ? trendColor(quote.price - Stocks.priceOf(breakEven)) : null,
                number: quote.price, samples: quote.samples, min: low - margin, max: high + margin
            };
        }
        return readings;
    }

    // One reason for all stocks, or "" as long as there's something to show
    readonly property string problem: {
        if (stocks.length === 0)
            return "NOT_CONFIGURED";
        const reasons = stocks.map(s => source.quotes[s.symbol] ? "" : source.errors[s.symbol] ?? "");
        return reasons.every(r => r && r !== "UNKNOWN") ? reasons[0] : "";
    }
    readonly property bool failing: Object.values(source.errors).some(r => r !== "UNKNOWN")

    NeonCore {
        id: neon
        widget: root
        title: "FIN.STOCKS"
        uniformRows: true
        offlineText: say(root.problem)
        statusText: {
            if (root.failing)
                return i18n("OFFLINE");
            if (Object.keys(source.quotes).length === 0)
                return root.stocks.length === 0 || Object.keys(source.errors).length > 0 ? "" : i18n("CONNECTING…");
            return (source.marketOpen ? i18nc("the stock market", "OPEN") : i18nc("the stock market", "CLOSED")) + (root.cfg.showGraph ? " // " + root.rangeTag : "");
        }
        metricInfo: root.stocks.map(s => {
            const name = (s.name || s.symbol).toUpperCase();
            return { key: s.symbol, name: name, label: name, short: name, chars: 7, kind: "number", panel: true,
                     hasSub: root.cfg.showExchange, trendChars: 8 };
        })
        shown: Stocks.toObject(root.stocks.map(s => [s.symbol, true]))
        graphed: Stocks.toObject(root.stocks.map(s => [s.symbol, root.cfg.showGraph]))
        readMetrics: root.readMetrics
    }
    Connections {
        target: root.cfg
        function onChangeOverChanged() { neon.refresh(); }
        function onShowCurrencyChanged() { neon.refresh(); }
        function onColorChangeChanged() { neon.refresh(); }
        function onColorBreakEvenChanged() { neon.refresh(); }
        function onRisingColorChanged() { neon.refresh(); }
        function onFallingColorChanged() { neon.refresh(); }
    }

    PriceSource {
        id: source
        symbols: root.stocks.map(s => s.symbol)
        range: Stocks.rangeOf(root.cfg.range).key
        interval: neon.updateInterval
        onUpdated: neon.refresh()
    }
}
