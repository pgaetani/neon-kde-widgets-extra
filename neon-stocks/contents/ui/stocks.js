// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

.pragma library

// Yahoo Finance's public web endpoints. They need no key, but are unofficial.
const API = "https://query1.finance.yahoo.com/";
const USER_AGENT = "neon-stocks/0.1.0 (+https://github.com/pgaetani/neon-kde-widgets-extra)";

// Periods for the graphs, and the time between their points
const RANGES = [
    { key: "1d", tag: "1D", step: "5m" },
    { key: "5d", tag: "5D", step: "30m" },
    { key: "1mo", tag: "1M", step: "60m" },
    { key: "3mo", tag: "3M", step: "1d" },
    { key: "6mo", tag: "6M", step: "1d" },
    { key: "ytd", tag: "YTD", step: "1d" },
    { key: "1y", tag: "1Y", step: "1d" },
    { key: "5y", tag: "5Y", step: "1wk" }
];
function rangeOf(key) { return RANGES.find(r => r.key === key) ?? RANGES.find(r => r.key === "ytd"); }
// Early in the year, a point per day would leave the year to date almost empty
function stepOf(range, now) { return range.key === "ytd" && now.getMonth() < 2 ? "60m" : range.step; }

// "aapl|Apple|120.5" -> { symbol: "AAPL", name: "Apple", breakEven: "120.5" }, or null
// if it isn't a symbol. The name and the break-even price can be empty or left out.
function parse(text) {
    const [symbol, name, breakEven] = String(text).split("|").map(t => t.trim());
    const s = symbol.toUpperCase();
    return /^[A-Z0-9.^=&-]{1,30}$/.test(s) ? { symbol: s, name: name ?? "", breakEven: breakEven ?? "" } : null;
}
function toLine(symbol, name, breakEven) {
    return [symbol, name.replace(/\|/g, " ").trim(), breakEven.trim()].join("|").replace(/\|+$/, "");
}
// The break-even price as a number, NaN if there's none. Accepts a decimal comma.
function priceOf(text) {
    const price = parseFloat(text.replace(",", "."));
    return price > 0 ? price : NaN;
}

// Yahoo splits Nasdaq by tier, and indexes, coins and currencies have no exchange
function exchangeOf(meta) {
    if (["INDEX", "CRYPTOCURRENCY", "CURRENCY"].includes(meta.instrumentType))
        return "";
    const name = meta.fullExchangeName ?? meta.exchangeName ?? "";
    return (/^Nasdaq/i.test(name) ? "Nasdaq" : name).toUpperCase();
}

// The saved list without duplicates and invalid entries
function parseAll(lines) {
    const seen = {};
    return Array.from(lines ?? []).map(parse).filter(s => s && !seen[s.symbol] && (seen[s.symbol] = true));
}

// The parts of a chart reply the widget uses, or null if there's no price in it
function readChart(body) {
    const result = body?.chart?.result?.[0];
    const meta = result?.meta;
    const price = meta?.regularMarketPrice;
    if (!(price > 0))
        return null;
    // Empty slots are null
    const samples = (result.indicators?.quote?.[0]?.close ?? []).filter(p => p > 0);
    if (samples.length > 0)
        samples[samples.length - 1] = price;       // the last slot can lag behind the price
    const percentSince = before => before > 0 ? (price / before - 1) * 100 : NaN;
    const hours = meta.currentTradingPeriod?.regular;
    return {
        price: price,
        decimals: meta.priceHint ?? 2,
        currency: meta.instrumentType === "INDEX" ? "" : meta.currency ?? "",
        exchange: exchangeOf(meta),
        dayChange: meta.regularMarketChangePercent ?? percentSince(meta.previousClose),
        rangeChange: percentSince(meta.chartPreviousClose ?? samples[0]),   // the close before the period
        samples: samples,
        opens: (hours?.start ?? 0) * 1000,         // the last or current session (ms)
        closes: (hours?.end ?? 0) * 1000
    };
}

function format(price, decimals) {
    if (price >= 10000)
        return price.toFixed(0);
    // 3 significant digits for prices below 1, as some coins cost a tiny fraction
    return price.toFixed(price >= 1 ? decimals : Math.min(10, Math.max(decimals, 2 - Math.floor(Math.log10(price)))));
}

// [[key, value], ...] -> object. Qt's JavaScript has no Object.fromEntries.
function toObject(entries) {
    const o = {};
    for (const [key, value] of entries)
        o[key] = value;
    return o;
}
