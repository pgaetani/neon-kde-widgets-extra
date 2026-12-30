// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kquickcontrols as KQuickControls
import "leagues.js" as Leagues
import "standings.js" as Standings

NeonConfigPage {
    id: page

    settingKeys: ["league", "group", "team", "teamName", "showResults", "showGoals", "showDifference",
                  "showZones", "zoneColor", "updateInterval"]
    property string cfg_league
    property string cfg_group
    property string cfg_team
    property string cfg_teamName
    property alias cfg_showResults: showResults.checked
    property alias cfg_showGoals: showGoals.checked
    property alias cfg_showDifference: showDifference.checked
    property alias cfg_showZones: showZones.checked
    property alias cfg_zoneColor: zoneColor.color
    property int cfg_updateInterval
    property var cfg_leagueDefault
    property var cfg_groupDefault
    property var cfg_teamDefault
    property var cfg_teamNameDefault
    property var cfg_showResultsDefault
    property var cfg_showGoalsDefault
    property var cfg_showDifferenceDefault
    property var cfg_showZonesDefault
    property var cfg_zoneColorDefault
    property var cfg_updateIntervalDefault

    readonly property int region: Math.max(0, Leagues.regionOf(cfg_league))

    function chooseLeague(code) {
        if (code === cfg_league)
            return;
        cfg_group = "";
        cfg_team = "";
        cfg_teamName = "";
        cfg_league = code;
    }

    // ---------- the league's teams and groups ----------
    property var table: null
    property string note: ""
    property int requests: 0             // replies for an earlier league are ignored

    function load() {
        const mine = ++requests;
        table = null;
        note = i18n("Loading the teams…");
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || mine !== page?.requests)
                return;
            const found = xhr.status === 200 ? Standings.parse(xhr.responseText) : null;
            const problem = Standings.problemOf(xhr.status, found);
            page.table = found;
            page.note = problem === "" ? ""
                      : problem === "NO_TABLE" ? i18n("This competition has no table at the moment.")
                      : i18n("The teams couldn't be loaded. Check your connection and try again.");
        };
        xhr.open("GET", Standings.address(cfg_league));
        xhr.setRequestHeader("User-Agent", Standings.USER_AGENT);
        xhr.send();
    }
    onCfg_leagueChanged: Qt.callLater(load)

    // The saved team and group stay in the lists while those aren't loaded, or no longer have them
    readonly property var teams: {
        const list = [];
        for (const g of table?.groups ?? [])
            for (const r of g.rows)
                if (!list.some(t => t.id === r.id))
                    list.push({ id: r.id, name: r.name });
        if (cfg_team && !list.some(t => t.id === cfg_team))
            list.push({ id: cfg_team, name: cfg_teamName || cfg_team });
        list.sort((a, b) => a.name.localeCompare(b.name));
        return [{ id: "", name: i18n("None") }].concat(list);
    }
    readonly property var groups: {
        const names = (table?.groups ?? []).map(g => g.name);
        if (cfg_group && !names.includes(cfg_group))
            names.push(cfg_group);
        return [{ id: "", name: i18n("The followed team's, or the first") }]
            .concat(names.map(n => ({ id: n, name: n })));
    }

    Kirigami.FormLayout {
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Country or region:")
            Layout.fillWidth: true
            model: Leagues.REGIONS.map(r => i18n(r.name))
            currentIndex: page.region
            onActivated: index => {
                page.chooseLeague(Leagues.REGIONS[index].leagues[0][0]);
                currentIndex = Qt.binding(() => page.region);
            }
        }
        QQC2.ComboBox {
            readonly property var leagues: Leagues.REGIONS[page.region].leagues
            readonly property int chosen: leagues.findIndex(l => l[0] === page.cfg_league)
            Kirigami.FormData.label: i18n("Competition:")
            Layout.fillWidth: true
            model: leagues.map(l => l[1])
            currentIndex: chosen
            // A new list puts it back to the first
            onModelChanged: currentIndex = Qt.binding(() => chosen)
            onActivated: index => {
                page.chooseLeague(leagues[index][0]);
                currentIndex = Qt.binding(() => chosen);
            }
        }
        QQC2.ComboBox {
            readonly property int chosen: page.teams.findIndex(t => t.id === page.cfg_team)
            Kirigami.FormData.label: i18n("Follow a team:")
            Layout.fillWidth: true
            model: page.teams.map(t => page.plain(t.name))
            currentIndex: chosen
            onModelChanged: currentIndex = Qt.binding(() => chosen)
            onActivated: index => {
                const team = page.teams[index];
                page.cfg_teamName = team.id ? team.name : "";
                page.cfg_team = team.id;
                currentIndex = Qt.binding(() => chosen);
            }
        }
        QQC2.Label {
            visible: text !== ""
            text: page.note
            textFormat: Text.PlainText
            opacity: 0.8
        }
        QQC2.ComboBox {
            readonly property int chosen: page.groups.findIndex(g => g.id === page.cfg_group)
            Kirigami.FormData.label: i18n("Group:")
            Layout.fillWidth: true
            visible: page.groups.length > 2
            model: page.groups.map(g => page.plain(g.name))
            currentIndex: chosen
            onModelChanged: currentIndex = Qt.binding(() => chosen)
            onActivated: index => {
                page.cfg_group = page.groups[index].id;
                currentIndex = Qt.binding(() => chosen);
            }
        }

        Item { Kirigami.FormData.isSection: true }
        QQC2.CheckBox {
            id: showResults
            Kirigami.FormData.label: i18n("Show, if there's room:")
            text: i18n("Won, drawn and lost")
        }
        QQC2.CheckBox {
            id: showGoals
            text: i18n("Goals for and against")
        }
        QQC2.CheckBox {
            id: showDifference
            text: i18n("Goal difference")
        }
        QQC2.CheckBox {
            id: showZones
            text: i18n("Places for qualification, promotion and relegation")
        }
        KQuickControls.ColorButton {
            id: zoneColor
            Kirigami.FormData.label: i18n("Qualification and promotion:")
            enabled: showZones.checked
            showAlphaChannel: false
        }
        QQC2.SpinBox {
            Kirigami.FormData.label: i18n("Update every (minutes):")
            from: 2
            to: 60
            value: Math.round(page.cfg_updateInterval / 60000)
            onValueModified: page.cfg_updateInterval = value * 60000
        }
    }
}
