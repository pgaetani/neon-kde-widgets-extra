// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtTest
import "../../neon-departures/contents/ui/board.js" as Board
import "../../neon-standings/contents/ui/standings.js" as Standings
import "../../neon-standings/contents/ui/leagues.js" as Leagues

Item {
    TestCase {
        name: "Board"
        readonly property double now: Date.UTC(2026, 0, 5, 12, 0)
        function stop(extra) { return Board.parseStop(JSON.stringify(Object.assign({ id: "nl_1", name: "Centraal", lat: 52.1, lon: 4.9 }, extra))); }
        function time(minutes) { return new Date(now + minutes * 60000).toISOString(); }
        function departure(minutes, extra) {
            return Object.assign({ tripId: "t" + minutes, mode: "TRAM", displayName: "2", headsign: "Zuid", realTime: true,
                                   place: { stopId: "s", name: "Utrecht, CS", departure: time(minutes), scheduledDeparture: time(minutes) } }, extra);
        }

        function test_unusableStops() {
            for (const text of ["", "{", "null", "3", "{}", "[]"])
                compare(Board.parseStop(text), null);
            compare(Board.parseStops(undefined).length, 0);
            compare(stop({ radius: -5, walk: "x" }).radius, 0);
        }
        function test_query() {
            verify(Board.query(stop({ id: "a&b=c d" })).includes("stopId=a%26b%3Dc%20d&"));
            verify(!Board.query(stop()).includes("&mode="));
            verify(Board.query(stop({ modes: "TRAM,nonsense" })).endsWith("&mode=TRAM"));
            verify(!Board.query(stop({ modes: "TRAIN,METRO,TRAM,BUS,FERRY" })).includes("&mode="));
            verify(Board.query(stop({ lines: "2" })).includes("n=150"));
        }
        function test_parseDepartures() {
            const late = departure(10, {});
            late.place.departure = time(13);
            late.place.track = "5"; late.place.scheduledTrack = "4";
            const [d] = Board.parseDepartures([late, { place: null }, { place: { departure: "never" } }]);
            compare(d.delay, 3);
            compare(d.tag, "TRM");
            compare(d.place, "CS");
            verify(d.trackChanged);
            compare(Board.delayText(d), "+3");
        }
        function test_lineMatches_data() {
            return [{ tag: "same", line: "2", filter: "2", want: true }, { tag: "not a prefix", line: "21", filter: "2", want: false },
                    { tag: "train type", line: "IC 2811", filter: "ic", want: true }, { tag: "other type", line: "ICE 5", filter: "IC", want: false }];
        }
        function test_lineMatches(d) { compare(Board.lineMatches(d.line, d.filter), d.want); }
        function rowsOf(s, departures, cancelled) {
            return Board.upcoming([s], { [Board.query(s)]: Board.parseDepartures(departures) }, now, cancelled);
        }
        function test_upcoming() {
            const rows = rowsOf(stop(), [departure(9), departure(-2), departure(3), departure(3)], true);
            compare(rows.map(r => r.minutes).join(), "3,9");           // sorted, without the past and duplicates
            compare(rowsOf(stop({ walk: 5 }), [departure(3), departure(9)], true).map(r => r.minutes).join(), "9");
            compare(rowsOf(stop({ to: "züid" }), [departure(3), departure(4, { headsign: "Noord" })], true).length, 1);
            compare(rowsOf(stop(), [departure(3, { cancelled: true })], false).length, 0);
            compare(rowsOf(stop(), [departure(3, { cancelled: true })], true).length, 1);
            verify(rowsOf(stop({ walk: 5 }), [departure(6)], true)[0].hurry);
        }
        function test_countdown() {
            compare([0, 1, 59, 60, 125].map(Board.countdown).join(), "NOW,1m,59m,1h00,2h05");
        }
    }

    TestCase {
        name: "Standings"
        function entry(id, rank, points, color) {
            return { team: { id: id, displayName: "Team " + id }, note: color ? { color: color } : undefined,
                     stats: [{ name: "rank", value: rank }, { name: "points", value: points }] };
        }
        function reply() {
            return JSON.stringify({ children: [
                { name: "2026-27 Cup - Group A", standings: { seasonDisplayName: "2026-2027 Cup", entries: [entry(2, 2, 5), entry(1, 1, 9, "#81D6AC"), {}] } },
                { name: "2026-27 Cup - Group B", standings: { entries: [entry(3, 1, 4)] } }, { name: "empty" }] });
        }
        function test_parse() {
            const table = Standings.parse(reply());
            compare(table.season, "2026-27");
            compare(table.groups.map(g => g.name).join(), "Group A,Group B");
            compare(table.groups[0].rows.map(r => r.id).join(), "1,2");
            compare(table.groups[0].rows[1].code, "TEA");
            compare(Standings.groupIndex(table.groups, "", "3"), 1);
            compare(Standings.groupIndex(table.groups, "Group A", "3"), 0);
            compare(Standings.groupIndex(table.groups, "gone", "gone"), 0);
        }
        function test_unusableReplies() {
            for (const text of ["", "<html>", "null", "[]", "{}", '{"children":[]}'])
                compare(Standings.parse(text), null);
        }
        function test_problems() {
            compare(Standings.problemOf(200, {}), "");
            compare(Standings.problemOf(200, null), "NO_TABLE");
            compare(Standings.problemOf(0, null), "OFFLINE");
            compare(Standings.problemOf(503, null), "ERROR_503");
        }
        function test_zone_data() {
            return [{ tag: "green", color: "#81D6AC", want: "up" }, { tag: "red", color: "##FF7F84", want: "down" },
                    { tag: "none", color: "", want: "" }, { tag: "nonsense", color: "red", want: "" }];
        }
        function test_zone(d) { compare(Standings.zoneOf(d.color), d.want); }
        function test_visibleRows() {
            const rows = [1, 2, 3, 4, 5].map(i => ({ id: String(i) }));
            const ids = (team, count) => Standings.visibleRows(rows, team, count).map(r => r.id).join("");
            compare(ids("", 3), "123");
            compare(ids("2", 3), "123");
            compare(ids("5", 3), "125");
            compare(ids("5", 9), "12345");
            compare(ids("5", 1), "5");
        }
        function test_address() { verify(Standings.address("../../x?y").endsWith("/..%2F..%2Fx%3Fy/standings")); }
    }

    TestCase {
        name: "Leagues"
        function test_list() {
            const codes = [];
            for (const region of Leagues.REGIONS) {
                verify(region.name && region.leagues.length > 0);
                for (const [code, name] of region.leagues) {
                    verify(/^[a-z0-9._]+$/.test(code), code);
                    verify(name, code);
                    verify(!codes.includes(code), code + " is listed twice");
                    codes.push(code);
                }
            }
            verify(codes.length > 100);
            compare(Leagues.nameOf("ned.1"), "Eredivisie");
            verify(!Leagues.nameOf("nonsense"));
        }
    }
}
