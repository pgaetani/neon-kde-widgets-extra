// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

.pragma library

// Keys are known to code/check.py too
const PERIODS = ["3h", "24h", "7d", "30d"];

const HOST = /^[a-z0-9_]([a-z0-9_.-]*[a-z0-9_.])?$/i;
const IPV6 = /^[0-9a-f:.]*:[0-9a-f:.]*:[0-9a-f:.]*$/i;

// How an address is checked: { kind: "HTTP" | "TCP" | "PING", target, host }, or null if
// it isn't an address. target is what check.py gets, and what the history is stored under.
function parseAddress(text) {
    const a = text.trim();
    if (/^https?:\/\//i.test(a)) {
        const host = a.replace(/^\w+:\/\//, "").replace(/[\/?#].*/, "");
        return host && !/[\s@]/.test(a.slice(0, a.indexOf(host) + host.length))
            ? { kind: "HTTP", target: a.replace(/^\w+/, s => s.toLowerCase()), host: host } : null;
    }
    const scheme = (a.match(/^(tcp|ping):\/\//i)?.[1] ?? "").toLowerCase();
    if (!scheme && /^(?!\w+:\/\/)[^\/\s@]+\/\S*$/.test(a))   // example.org/page
        return parseAddress("http://" + a);
    const rest = a.replace(/^(tcp|ping):\/\//i, "").replace(/\/$/, "");
    let host = rest, port = "";
    const split = rest.match(/^(\[.*\]|[^:]*):(\d+)$/);
    if (split && !IPV6.test(rest)) {
        host = split[1];
        port = split[2];
    }
    const bare = host.replace(/^\[(.*)\]$/, "$1");
    const v6 = IPV6.test(bare);
    if (!v6 && !HOST.test(host))
        return null;
    const written = v6 ? "[" + bare + "]" : host;
    if (port)
        return scheme !== "ping" && port >= 1 && port <= 65535
            ? { kind: "TCP", target: "tcp://" + written + ":" + Number(port), host: written + ":" + Number(port) } : null;
    return scheme !== "tcp" ? { kind: "PING", target: "ping://" + written, host: bare } : null;
}

// "address name" -> { address, name }
function parseLine(line) {
    const match = String(line).trim().match(/^(\S*)\s*(.*)$/);
    return { address: match[1], name: match[2] };
}

// The services to check, without duplicates and invalid addresses
function parseAll(lines) {
    const seen = {};
    const list = [];
    for (const line of Array.from(lines ?? [])) {
        const entry = parseLine(line);
        const a = parseAddress(entry.address);
        if (a && !seen[a.target]) {
            seen[a.target] = true;
            list.push({ target: a.target, kind: a.kind, host: a.host, name: entry.name || a.host.replace(/^www\./, "") });
        }
    }
    return list;
}

// Seconds -> "45S", "12M", "3H 20M", "6D 4H"
function duration(seconds) {
    const s = Math.max(0, Math.round(seconds));
    const pair = (a, b, big, small) => a + big + (b > 0 ? " " + b + small : "");
    return s < 60 ? s + "S" : s < 3600 ? Math.floor(s / 60) + "M"
         : s < 86400 ? pair(Math.floor(s / 3600), Math.floor(s / 60) % 60, "H", "M")
         : pair(Math.floor(s / 86400), Math.floor(s / 3600) % 24, "D", "H");
}
function responseTime(ms) {
    return ms === null || ms === undefined ? "" : ms < 1 ? "<1 MS" : ms < 10000 ? Math.round(ms) + " MS" : (ms / 1000).toFixed(1) + " S";
}
// Rounded down, so that 100% always means that no check failed
function percent(p) {
    if (p === null || p === undefined)
        return "--%";
    return p >= 100 ? "100%" : p >= 10 ? (Math.floor(p * 10) / 10).toFixed(1) + "%" : (Math.floor(p * 100) / 100).toFixed(1) + "%";
}

// Joins every `size` bars into one, counted from the newest, for narrow widgets
function mergeBars(bars, size) {
    if (size <= 1)
        return bars;
    const merged = [];
    for (let end = bars.length; end > 0; end -= size) {
        const part = bars.slice(Math.max(0, end - size), end);
        const checks = part.reduce((sum, b) => sum + b[0], 0), ups = part.reduce((sum, b) => sum + b[1], 0);
        merged.unshift([checks, ups, ups > 0 ? part.reduce((sum, b) => sum + (b[2] ?? 0) * b[1], 0) / ups : null]);
    }
    return merged;
}
