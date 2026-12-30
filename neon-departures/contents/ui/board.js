// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

.pragma library

// Transitous, a free community-run service: https://transitous.org/api/
const API = "https://api.transitous.org/api/";
// Their usage policy asks for the application, its version and a way to reach its developers.
const USER_AGENT = "neon-departures/0.1.0 (+https://github.com/pgaetani/neon-kde-widgets-extra)";

// What the settings call a mode -> the API's names, and the tag shown on the board
const MODES = [
    { key: "TRAIN", tag: "TRN", api: ["HIGHSPEED_RAIL", "LONG_DISTANCE", "NIGHT_RAIL", "REGIONAL_RAIL", "SUBURBAN"] },
    { key: "METRO", tag: "MTR", api: ["SUBWAY"] },
    { key: "TRAM", tag: "TRM", api: ["TRAM"] },
    { key: "BUS", tag: "BUS", api: ["BUS", "COACH"] },
    { key: "FERRY", tag: "FRY", api: ["FERRY"] }
];

function modeOf(apiMode) { return MODES.find(m => m.api.includes(apiMode)); }

// ---------- stops ----------

// One saved stop, or null if it's unusable. Fields:
//   id, name, lat, lon   as found by the stop search
//   radius               m, also include the stops around it; 0 = only this one
//   modes                "TRAIN,TRAM", keys from MODES; "" = all
//   lines, to            comma-separated filters; "" = all
//   walk                 minutes to get there: earlier departures are left out
function parseStop(text) {
    let s = null;
    try { s = JSON.parse(text); } catch (e) { /* handled below */ }
    if (!s || !s.id)
        return null;
    return {
        id: String(s.id), name: String(s.name || s.id),
        lat: Number(s.lat) || 0, lon: Number(s.lon) || 0,
        radius: Math.max(0, Number(s.radius) || 0), modes: String(s.modes || ""),
        lines: String(s.lines || ""), to: String(s.to || ""), walk: Math.max(0, Number(s.walk) || 0)
    };
}
function parseStops(lines) { return Array.from(lines ?? []).map(parseStop).filter(s => s); }

function split(list) { return String(list).split(",").map(x => x.trim()).filter(x => x); }

// The request for a stop, without the time. Also identifies its results.
function query(stop) {
    // Lines and destinations are filtered here, so ask for more to have enough left
    const count = stop.lines || stop.to ? 150 : 50;
    const modes = split(stop.modes).map(k => MODES.find(m => m.key === k)).filter(m => m);
    let q = "v5/stoptimes?withAlerts=false&n=" + count + "&stopId=" + encodeURIComponent(stop.id);
    // The position is used if the stop's ID ever changes, and needs a radius
    if (stop.lat || stop.lon)
        q += "&center=" + stop.lat + "," + stop.lon + "&radius=" + (stop.radius || 20);
    if (modes.length > 0 && modes.length < MODES.length)
        q += "&mode=" + modes.map(m => m.api.join(",")).join(",");
    return q;
}

// ---------- departures ----------

// The API's stopTimes -> what the board needs
function parseDepartures(stopTimes) {
    const result = [];
    for (const s of stopTimes) {
        const p = s.place ?? {};
        const planned = Date.parse(p.scheduledDeparture ?? p.departure);
        const time = Date.parse(p.departure ?? p.scheduledDeparture);
        if (isNaN(planned) || isNaN(time))
            continue;
        const track = p.track ?? p.scheduledTrack ?? "";
        result.push({
            id: [s.tripId, p.stopId, planned].join(" "),
            planned: planned, time: time,
            delay: Math.round((time - planned) / 60000),       // minutes, negative = early
            live: !!s.realTime,
            cancelled: !!(s.cancelled || s.tripCancelled || p.cancelled),
            line: String(s.displayName || s.routeShortName || ""),
            tag: modeOf(s.mode)?.tag ?? "",
            to: String(s.headsign || s.tripTo?.name || ""),
            place: placeName(p.name ?? ""),
            track: String(track),
            trackChanged: !!p.scheduledTrack && String(track) !== String(p.scheduledTrack)
        });
    }
    return result;
}

// "Utrecht, CS Centrumzijde" -> "CS Centrumzijde"
function placeName(name) {
    const comma = name.indexOf(", ");
    return comma > 0 ? name.slice(comma + 2) : name;
}

function plain(text) { return String(text).normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase(); }

// "2" is only line 2; letters alone are a train type, so "IC" is every IC
function lineMatches(line, filter) {
    const l = plain(line).replace(/\s/g, ""), f = plain(filter).replace(/\s/g, "");
    return l === f || (/^[a-z]+$/.test(f) && l.startsWith(f) && /^\d/.test(l.slice(f.length)));
}

function matches(departure, lines, destinations) {
    return (lines.length === 0 || lines.some(f => lineMatches(departure.line, f)))
        && (destinations.length === 0 || destinations.some(f => plain(departure.to).includes(plain(f))));
}

// All stops in one list, soonest first, without what's gone or can't be reached.
// boards: query(stop) -> departures
function upcoming(stops, boards, now, withCancelled) {
    const seen = {}, rows = [];
    for (const stop of stops) {
        const lines = split(stop.lines), destinations = split(stop.to);
        for (const d of boards[query(stop)] ?? []) {
            const minutes = Math.floor((d.time - now) / 60000);
            // Nothing leaves at the exact start of its minute: keep it for a moment
            if (d.time < now + stop.walk * 60000 - 30000 || seen[d.id]
                    || (d.cancelled && !withCancelled) || !matches(d, lines, destinations))
                continue;
            seen[d.id] = true;
            rows.push(Object.assign({}, d, {
                minutes: Math.max(0, minutes),
                hurry: !d.cancelled && minutes - stop.walk <= 1      // time to go
            }));
        }
    }
    return rows.sort((a, b) => a.time - b.time || a.planned - b.planned);
}

// ---------- texts ----------

// "" = now
function countdown(minutes) {
    return minutes < 1 ? "" : minutes < 60 ? minutes + "m"
         : Math.floor(minutes / 60) + "h" + String(minutes % 60).padStart(2, "0");
}
function delayText(d) {
    return d.cancelled ? "" : d.delay > 0 ? "+" + d.delay : d.delay < 0 ? "-" + -d.delay : "";
}
