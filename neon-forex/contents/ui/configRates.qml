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
import "pairs.js" as Pairs

NeonConfigPage {
    id: page

    settingKeys: ["pairs", "showGraph", "graphDays", "changeOver", "updateInterval"]
    property var cfg_pairs: []
    property alias cfg_showGraph: showGraph.checked
    property int cfg_graphDays
    property alias cfg_changeOver: changeOver.currentIndex
    property int cfg_updateInterval
    property var cfg_pairsDefault
    property var cfg_showGraphDefault
    property var cfg_graphDaysDefault
    property var cfg_changeOverDefault
    property var cfg_updateIntervalDefault

    property bool saving: false
    property var names: null             // code -> currency name; null until known

    function load() {
        pairModel.clear();
        for (const p of Pairs.parseAll(cfg_pairs))
            pairModel.append({ base: p.base, quote: p.quote });
        if (pairModel.count === 0)
            pairModel.append({ base: "EUR", quote: "" });
    }
    // Not in the button itself: removing its row ends the button's code there and then
    function remove(index) {
        pairModel.remove(index);
        save();
    }
    function save() {
        const lines = [];
        for (let i = 0; i < pairModel.count; i++)
            lines.push(pairModel.get(i).base + "/" + pairModel.get(i).quote);
        saving = true;
        cfg_pairs = Pairs.parseAll(lines).map(p => p.key);
        saving = false;
    }
    function describe(base, quote) {
        if (!Pairs.parse(base + "/" + quote))
            return i18n("Enter two currency codes, e.g. EUR and USD");
        if (!names)
            return "";
        const unknown = [base, quote].find(c => !names[c]);
        return unknown ? i18n("Unknown currency: %1", unknown) : i18n("%1 to %2", names[base], names[quote]);
    }

    onCfg_pairsChanged: if (!saving) load()
    Component.onCompleted: {
        load();
        // Only for the names next to the codes; without a connection they're left out
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || xhr.status !== 200 || !page)
                return;
            try {
                page.names = Pairs.toObject(JSON.parse(xhr.responseText).map(c => [c.iso_code, c.name]));
            } catch (e) { /* not JSON */ }
        };
        xhr.open("GET", "https://api.frankfurter.dev/v2/currencies");
        xhr.send();
    }

    ListModel { id: pairModel }

    component CodeField: QQC2.TextField {
        Layout.preferredWidth: Kirigami.Units.gridUnit * 4
        maximumLength: 5
        font.capitalization: Font.AllUppercase
        inputMethodHints: Qt.ImhUppercaseOnly | Qt.ImhNoPredictiveText
        validator: RegularExpressionValidator { regularExpression: /[A-Za-z]*/ }
    }

    ColumnLayout {
        spacing: Kirigami.Units.smallSpacing

        Repeater {
            model: pairModel
            RowLayout {
                id: entry
                required property int index
                required property string base
                required property string quote

                // Set once, not bound: the fields write to the model themselves
                Component.onCompleted: { baseField.text = base; quoteField.text = quote; }

                CodeField {
                    id: baseField
                    placeholderText: "EUR"
                    Accessible.name: i18n("From currency")
                    onTextEdited: { pairModel.setProperty(entry.index, "base", text.toUpperCase()); page.save(); }
                }
                QQC2.Label { text: "→" }
                CodeField {
                    id: quoteField
                    placeholderText: "USD"
                    Accessible.name: i18n("To currency")
                    onTextEdited: { pairModel.setProperty(entry.index, "quote", text.toUpperCase()); page.save(); }
                }
                QQC2.Label {
                    Layout.fillWidth: true
                    text: page.describe(entry.base, entry.quote)
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    opacity: 0.8
                }
                QQC2.ToolButton {
                    icon.name: "arrow-up"
                    text: i18n("Move up")
                    display: QQC2.AbstractButton.IconOnly
                    enabled: entry.index > 0
                    onClicked: { pairModel.move(entry.index, entry.index - 1, 1); page.save(); }
                }
                QQC2.ToolButton {
                    icon.name: "arrow-down"
                    text: i18n("Move down")
                    display: QQC2.AbstractButton.IconOnly
                    enabled: entry.index < pairModel.count - 1
                    onClicked: { pairModel.move(entry.index, entry.index + 1, 1); page.save(); }
                }
                QQC2.ToolButton {
                    icon.name: "edit-delete-remove"
                    text: i18n("Remove")
                    display: QQC2.AbstractButton.IconOnly
                    onClicked: page.remove(entry.index)
                }
            }
        }
        QQC2.Button {
            text: i18n("Add Pair")
            icon.name: "list-add"
            onClicked: pairModel.append({ base: "EUR", quote: "" })
        }

        Kirigami.FormLayout {
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.largeSpacing
            QQC2.CheckBox {
                id: showGraph
                Kirigami.FormData.label: i18n("Graphs:")
                text: i18n("Show history graphs")
            }
            QQC2.ComboBox {
                id: period
                readonly property var choices: [7, 30, 90, 180, 365]
                Kirigami.FormData.label: i18n("Period:")
                model: choices.map(d => i18n("%1 days", d))
                currentIndex: choices.indexOf(page.cfg_graphDays)
                onActivated: index => {
                    page.cfg_graphDays = choices[index];
                    currentIndex = Qt.binding(() => choices.indexOf(page.cfg_graphDays));
                }
            }
            QQC2.ComboBox {
                id: changeOver
                implicitContentWidthPolicy: QQC2.ComboBox.WidestText
                Kirigami.FormData.label: i18n("Show change:")
                model: [i18n("Since the day before"), i18n("Over the whole period")]
            }
            QQC2.SpinBox {
                Kirigami.FormData.label: i18n("Update every (minutes):")
                from: 15
                to: 1440
                stepSize: 15
                value: Math.round(page.cfg_updateInterval / 60000)
                onValueModified: page.cfg_updateInterval = value * 60000
            }
            QQC2.Label {
                Layout.maximumWidth: Kirigami.Units.gridUnit * 20
                text: i18n("Rates come from frankfurter.dev, which combines the reference rates of central banks. They change about once a day and are not live market prices.")
                wrapMode: Text.WordWrap
                font: Kirigami.Theme.smallFont
                opacity: 0.8
            }
        }
    }
}
