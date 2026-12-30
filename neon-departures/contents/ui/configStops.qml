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
import "board.js" as Board

NeonConfigPage {
    id: page

    settingKeys: ["stops", "showPlace", "showCountdown", "showCancelled", "panelCount", "updateInterval"]
    property var cfg_stops: []
    property alias cfg_showPlace: showPlace.checked
    property alias cfg_showCountdown: showCountdown.checked
    property alias cfg_showCancelled: showCancelled.checked
    property alias cfg_panelCount: panelCount.value
    property int cfg_updateInterval
    property var cfg_stopsDefault
    property var cfg_showPlaceDefault
    property var cfg_showCountdownDefault
    property var cfg_showCancelledDefault
    property var cfg_panelCountDefault
    property var cfg_updateIntervalDefault

    readonly property var modeNames: ({
        TRAIN: i18n("Train"), METRO: i18n("Metro"), TRAM: i18n("Tram"), BUS: i18n("Bus"), FERRY: i18n("Ferry")
    })
    property bool saving: false

    function load() {
        stopModel.clear();
        for (const stop of Board.parseStops(cfg_stops))
            stopModel.append(stop);
    }
    // Not in the button itself: removing its row ends the button's code there and then
    function remove(index) {
        stopModel.remove(index);
        save();
    }
    function save() {
        const lines = [];
        for (let i = 0; i < stopModel.count; i++) {
            const s = stopModel.get(i);
            lines.push(JSON.stringify({ id: s.id, name: s.name, lat: s.lat, lon: s.lon, radius: s.radius,
                                        modes: s.modes, lines: s.lines, to: s.to, walk: s.walk }));
        }
        saving = true;
        cfg_stops = lines;
        saving = false;
    }
    function change(index, key, value) {
        stopModel.setProperty(index, key, value);
        save();
    }
    onCfg_stopsChanged: if (!saving) load()
    Component.onCompleted: load()

    // ---------- search ----------
    property var results: []
    property string searchNote: ""
    property int searches: 0             // replies to an older search are ignored

    function search(text) {
        const mine = ++searches;
        results = [];
        searchNote = "";
        if (text.length < 3)
            return;
        searchNote = i18n("Searching…");
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || mine !== page?.searches)
                return;
            let found = null;
            try { found = JSON.parse(xhr.responseText); } catch (e) { /* not JSON */ }
            if (xhr.status !== 200 || !Array.isArray(found)) {
                page.searchNote = i18n("The search didn't work. Check your connection and try again.");
                return;
            }
            page.results = found.filter(f => f.type === "STOP" && f.id).slice(0, 8);
            page.searchNote = page.results.length === 0 ? i18n("No stops found") : "";
        };
        xhr.open("GET", Board.API + "v1/geocode?type=STOP&language=en&text=" + encodeURIComponent(text));
        xhr.setRequestHeader("User-Agent", Board.USER_AGENT);
        xhr.send();
    }
    // "Amsterdam, NL · Tram, Bus"
    function describe(stop) {
        const town = (stop.areas ?? []).find(a => a.default)?.name;
        const modes = Board.MODES.filter(m => (stop.modes ?? []).some(a => m.api.includes(a))).map(m => modeNames[m.key]);
        return [[town, stop.country].filter(t => t).join(", "), modes.join(", ")].filter(t => t).join(" · ");
    }
    function add(stop) {
        stopModel.append(Board.parseStop(JSON.stringify({ id: stop.id, name: stop.name, lat: stop.lat, lon: stop.lon })));
        save();
        searchField.clear();
        search("");
    }

    ListModel { id: stopModel }
    Timer {
        id: typing
        interval: 500
        onTriggered: page.search(searchField.text.trim())
    }

    ColumnLayout {
        spacing: Kirigami.Units.smallSpacing

        Kirigami.SearchField {
            id: searchField
            Layout.fillWidth: true
            placeholderText: i18n("Find a station or stop to add, e.g. Utrecht Centraal")
            Accessible.name: placeholderText
            autoAccept: false
            onTextEdited: typing.restart()
            onAccepted: { typing.stop(); page.search(text.trim()); }
        }
        QQC2.Label {
            visible: text !== ""
            text: page.searchNote
            textFormat: Text.PlainText
            opacity: 0.8
        }
        Repeater {
            model: page.results
            QQC2.ItemDelegate {
                id: result
                required property var modelData
                Layout.fillWidth: true
                icon.name: "list-add"
                text: page.plain(modelData.name + "  (" + page.describe(modelData) + ")")
                onClicked: page.add(modelData)
            }
        }

        // ---------- the stops ----------
        QQC2.Label {
            visible: stopModel.count === 0
            Layout.topMargin: Kirigami.Units.largeSpacing
            text: i18n("No stops yet.")
            opacity: 0.8
        }
        Repeater {
            model: stopModel
            ColumnLayout {
                id: entry
                required property int index
                required property string name
                required property int radius
                required property string modes
                required property string lines
                required property string to
                required property int walk

                Layout.fillWidth: true
                Layout.topMargin: Kirigami.Units.largeSpacing
                spacing: Kirigami.Units.smallSpacing

                // Set once, not bound: the fields write to the model themselves
                Component.onCompleted: { nameField.text = name; linesField.text = lines; toField.text = to; }

                Kirigami.Separator { Layout.fillWidth: true }
                RowLayout {
                    QQC2.TextField {
                        id: nameField
                        Layout.fillWidth: true
                        font.bold: true
                        placeholderText: i18n("Name")
                        Accessible.name: i18n("Name")
                        onTextEdited: page.change(entry.index, "name", text)
                    }
                    QQC2.ToolButton {
                        icon.name: "arrow-up"
                        text: i18n("Move up")
                        display: QQC2.AbstractButton.IconOnly
                        enabled: entry.index > 0
                        onClicked: { stopModel.move(entry.index, entry.index - 1, 1); page.save(); }
                    }
                    QQC2.ToolButton {
                        icon.name: "arrow-down"
                        text: i18n("Move down")
                        display: QQC2.AbstractButton.IconOnly
                        enabled: entry.index < stopModel.count - 1
                        onClicked: { stopModel.move(entry.index, entry.index + 1, 1); page.save(); }
                    }
                    QQC2.ToolButton {
                        icon.name: "edit-delete-remove"
                        text: i18n("Remove")
                        display: QQC2.AbstractButton.IconOnly
                        onClicked: page.remove(entry.index)
                    }
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.largeSpacing
                    Repeater {
                        model: Board.MODES
                        QQC2.CheckBox {
                            required property var modelData
                            readonly property var chosen: Board.split(entry.modes)
                            text: page.modeNames[modelData.key]
                            checked: chosen.length === 0 || chosen.includes(modelData.key)
                            onToggled: {
                                const all = Board.MODES.map(m => m.key);
                                const before = chosen.length === 0 ? all : chosen;
                                const after = all.filter(k => k === modelData.key ? !before.includes(k) : before.includes(k));
                                // None at all would be an empty board: back to everything
                                page.change(entry.index, "modes", after.length === all.length ? "" : after.join(","));
                                checked = Qt.binding(() => chosen.length === 0 || chosen.includes(modelData.key));
                            }
                        }
                    }
                }
                GridLayout {
                    Layout.fillWidth: true
                    columns: 4
                    QQC2.Label { text: i18n("Lines:") }
                    QQC2.TextField {
                        id: linesField
                        Layout.fillWidth: true
                        placeholderText: i18n("All, or e.g. 2, 12, IC")
                        Accessible.name: i18n("Lines:")
                        onTextEdited: page.change(entry.index, "lines", text)
                    }
                    QQC2.Label { text: i18n("Final stop:") }
                    QQC2.TextField {
                        id: toField
                        Layout.fillWidth: true
                        placeholderText: i18n("All, or part of the name")
                        Accessible.name: i18n("Final stop:")
                        onTextEdited: page.change(entry.index, "to", text)
                    }
                    QQC2.Label { text: i18n("Include:") }
                    QQC2.ComboBox {
                        id: around
                        readonly property var choices: [0, 100, 200, 300, 500]
                        Layout.fillWidth: true
                        model: choices.map(m => m === 0 ? i18n("Only this stop") : i18n("Stops within %1 m", m))
                        currentIndex: choices.indexOf(entry.radius)
                        onActivated: index => {
                            page.change(entry.index, "radius", choices[index]);
                            currentIndex = Qt.binding(() => choices.indexOf(entry.radius));
                        }
                    }
                    QQC2.Label { text: i18n("Time to get there:") }
                    QQC2.SpinBox {
                        Layout.fillWidth: true
                        from: 0
                        to: 120
                        value: entry.walk
                        textFromValue: v => i18n("%1 min", v)
                        valueFromText: t => parseInt(t) || 0
                        onValueModified: page.change(entry.index, "walk", value)
                    }
                }
            }
        }

        // ---------- the board ----------
        Kirigami.FormLayout {
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.largeSpacing * 2
            QQC2.CheckBox {
                id: showCountdown
                Kirigami.FormData.label: i18n("Show:")
                text: i18n("Minutes until departure")
            }
            QQC2.CheckBox {
                id: showPlace
                text: i18n("Where it leaves from, if there are several stops")
            }
            QQC2.CheckBox {
                id: showCancelled
                text: i18n("Cancelled departures")
            }
            QQC2.SpinBox {
                id: panelCount
                Kirigami.FormData.label: i18n("Departures in a panel:")
                from: 1
                to: 5
            }
            QQC2.SpinBox {
                Kirigami.FormData.label: i18n("Update every (seconds):")
                from: 30
                to: 600
                stepSize: 30
                value: Math.round(page.cfg_updateInterval / 1000)
                onValueModified: page.cfg_updateInterval = value * 1000
            }
            Kirigami.UrlButton {
                Kirigami.FormData.label: i18n("Data:")
                text: i18n("Transitous and its sources")
                url: "https://transitous.org/sources/"
            }
        }
    }
}
