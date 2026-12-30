// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

.pragma library

// ESPN's public web endpoint. It needs no key, but is unofficial.
const API = "https://site.api.espn.com/apis/v2/sports/soccer/";
const USER_AGENT = "neon-standings/0.1.0 (+https://github.com/pgaetani/neon-kde-widgets-extra)";

function address(league) { return API + encodeURIComponent(league) + "/standings"; }

// "" if the reply can be used, else the reason it can't
function problemOf(status, table) {
    return status === 0 ? "OFFLINE" : status === 429 ? "RATE_LIMITED"
         : status === 400 || status === 404 ? "UNKNOWN_LEAGUE" : status !== 200 ? "ERROR_" + status
         : !table ? "NO_TABLE" : "";
}

// A reply's text -> { season, groups: [{ name, rows }] }, or null if there's no table in it
function parse(text) {
    let body = null;
    try { body = JSON.parse(text); } catch (e) { return null; }
    const groups = (body?.children ?? []).map(c => ({
        name: groupName(c.name ?? ""),
        rows: (c.standings?.entries ?? []).map(readRow).filter(r => r)
                  .sort((a, b) => a.rank - b.rank || b.points - a.points)      // they come in any order
    })).filter(g => g.rows.length > 0);
    if (groups.length === 0)
        return null;
    const season = String(body.children[0].standings?.seasonDisplayName ?? "").match(/\d{4}(-\d{2,4})?/);
    return { season: season ? season[0].replace(/-\d\d(\d\d)$/, "-$1") : "", groups: groups };
}

// "2026-27 CAF Champions League - Group A" -> "Group A"
function groupName(name) { return name.split(" - ").pop().trim(); }

function readRow(entry) {
    const team = entry.team;
    if (!team?.id)
        return null;
    const stats = {};
    for (const s of entry.stats ?? [])
        stats[s.name] = Number(s.value) || 0;
    const stat = name => stats[name] ?? 0;
    const name = team.displayName || team.name || "?";
    return {
        id: String(team.id), name: name, shortName: team.shortDisplayName || name,
        code: team.abbreviation || name.slice(0, 3).toUpperCase(),
        rank: stat("rank"), played: stat("gamesPlayed"), won: stat("wins"), drawn: stat("ties"), lost: stat("losses"),
        scored: stat("pointsFor"), against: stat("pointsAgainst"), difference: stat("pointDifferential"),
        points: stat("points"),
        zone: entry.note ? zoneOf(entry.note.color) : ""
    };
}

// What a place means. The descriptions differ per competition, but the colors are always the
// same few: green is good, red is bad, their paler versions are playoffs, blue-gray is the rest.
function zoneOf(color) {
    const hex = /([0-9a-f]{6})$/i.exec(color ?? "");         // some start with "##"
    if (!hex)
        return "";
    const [r, g, b] = [0, 2, 4].map(i => parseInt(hex[1].slice(i, i + 2), 16));
    if (r > g + 30)
        return b < 0x90 ? "down" : "maybeDown";
    if (g > b + 10)
        return r < 0xa0 ? "up" : "maybeUp";
    return "other";
}

// Position of the group to show: the chosen one, else the one with the team, else the first
function groupIndex(groups, chosen, team) {
    const named = chosen ? groups.findIndex(g => g.name === chosen) : -1;
    return Math.max(0, named >= 0 ? named : team ? groups.findIndex(g => g.rows.some(r => r.id === team)) : 0);
}

// The top of the table, as many rows as fit. If the team isn't among them, it takes the last one.
function visibleRows(rows, team, count) {
    const place = rows.findIndex(r => r.id === team);
    return place < count ? rows.slice(0, count) : rows.slice(0, count - 1).concat([rows[place]]);
}

function signed(n) { return n > 0 ? "+" + n : String(n); }
