// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

.pragma library

// "eur/usd" -> { key: "EUR/USD", base: "EUR", quote: "USD" }, or null if it isn't a pair
function parse(text) {
    const m = /^\s*([A-Z]{3,5})\s*\/\s*([A-Z]{3,5})\s*$/.exec(String(text).toUpperCase());
    return m ? { key: m[1] + "/" + m[2], base: m[1], quote: m[2] } : null;
}

// The saved list without duplicates and invalid entries
function parseAll(lines) {
    const seen = {};
    return Array.from(lines ?? []).map(parse).filter(p => p && !seen[p.key] && (seen[p.key] = true));
}

// About 5 significant digits, so weak and strong currencies are equally precise
function format(rate) {
    if (!(rate > 0))
        return "--";
    const magnitude = Math.floor(Math.log10(rate));
    return rate.toFixed(magnitude >= 4 ? 0 : magnitude >= 1 ? 2 : Math.min(10, 4 - magnitude));
}

// [[key, value], ...] -> object. Qt's JavaScript has no Object.fromEntries.
function toObject(entries) {
    const o = {};
    for (const [key, value] of entries)
        o[key] = value;
    return o;
}
