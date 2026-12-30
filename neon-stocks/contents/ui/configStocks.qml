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
import "stocks.js" as Stocks

NeonConfigPage {
    id: page

    settingKeys: ["stocks", "showGraph", "range", "changeOver", "showExchange", "showCurrency",
                  "colorChange", "colorBreakEven", "risingColor", "fallingColor", "updateInterval"]
    property var cfg_stocks: []
    property alias cfg_showGraph: showGraph.checked
    property string cfg_range
    property alias cfg_changeOver: changeOver.currentIndex
    property alias cfg_showCurrency: showCurrency.checked
    property alias cfg_showExchange: showExchange.checked
    property alias cfg_colorChange: colorChange.checked
    property alias cfg_colorBreakEven: colorBreakEven.checked
    property alias cfg_risingColor: risingColor.color
    property alias cfg_fallingColor: fallingColor.color
    property int cfg_updateInterval
    property var cfg_stocksDefault
    property var cfg_showGraphDefault
    property var cfg_rangeDefault
    property var cfg_changeOverDefault
    property var cfg_showCurrencyDefault
    property var cfg_showExchangeDefault
    property var cfg_colorChangeDefault
    property var cfg_colorBreakEvenDefault
    property var cfg_risingColorDefault
    property var cfg_fallingColorDefault
    property var cfg_updateIntervalDefault

    readonly property var rangeNames: ({
        "1d": i18n("1 day"), "5d": i18n("5 days"), "1mo": i18n("1 month"), "3mo": i18n("3 months"),
        "6mo": i18n("6 months"), "ytd": i18n("Year to date"), "1y": i18n("1 year"), "5y": i18n("5 years")
    })
    property bool saving: false

    function load() {
        stockModel.clear();
        for (const s of Stocks.parseAll(cfg_stocks))
            stockModel.append(s);
    }
    // Not in the button itself: removing its row ends the button's code there and then
    function remove(index) {
        stockModel.remove(index);
        save();
    }
    function save() {
        const lines = [];
        for (let i = 0; i < stockModel.count; i++) {
            const s = stockModel.get(i);
            lines.push(Stocks.toLine(s.symbol, s.name, s.breakEven));
        }
        saving = true;
        cfg_stocks = lines;
        saving = false;
    }
    onCfg_stocksChanged: if (!saving) load()
    Component.onCompleted: load()

    // ---------- search ----------
    property var results: []
    property string searchNote: ""
    property int searches: 0             // replies to an older search are ignored

    function search(text) {
        const mine = ++searches;
        results = [];
        searchNote = "";
        if (text === "")
            return;
        searchNote = i18n("Searching…");
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || mine !== page?.searches)
                return;
            let found = null;
            try { found = JSON.parse(xhr.responseText).quotes; } catch (e) { /* not JSON */ }
            if (xhr.status !== 200 || !Array.isArray(found)) {
                page.searchNote = i18n("The search didn't work. Check your connection and try again.");
                return;
            }
            page.results = found.filter(f => f.symbol && Stocks.parse(f.symbol)).slice(0, 8);
            page.searchNote = page.results.length === 0 ? i18n("Nothing found") : "";
        };
        xhr.open("GET", Stocks.API + "v1/finance/search?quotesCount=8&newsCount=0&q=" + encodeURIComponent(text));
        xhr.setRequestHeader("User-Agent", Stocks.USER_AGENT);
        xhr.send();
    }
    function add(found) {
        const symbol = Stocks.parse(found.symbol).symbol;
        let known = false;
        for (let i = 0; i < stockModel.count; i++)
            known = known || stockModel.get(i).symbol === symbol;
        if (!known) {
            // Symbols such as ^GSPC and GC=F say little, so those start with a name
            const name = /[\^=]/.test(symbol) ? (found.shortname ?? "").slice(0, nameLength).trim() : "";
            stockModel.append({ symbol: symbol, name: name, breakEven: "" });
            save();
        }
        searchField.clear();
        search("");
    }
    readonly property int nameLength: 14

    ListModel { id: stockModel }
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
            placeholderText: i18n("Find a stock, index, fund or coin to add, e.g. Apple or AAPL")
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
                required property var modelData
                Layout.fillWidth: true
                icon.name: "list-add"
                text: page.plain((modelData.longname ?? modelData.shortname ?? modelData.symbol) + "  ("
                      + [modelData.symbol, modelData.exchDisp, modelData.typeDisp].filter(t => t).join(" · ") + ")")
                onClicked: page.add(modelData)
            }
        }

        // ---------- the stocks ----------
        QQC2.Label {
            visible: stockModel.count === 0
            Layout.topMargin: Kirigami.Units.largeSpacing
            text: i18n("No stocks yet.")
            opacity: 0.8
        }
        Repeater {
            model: stockModel
            RowLayout {
                id: entry
                required property int index
                required property string symbol
                required property string name
                required property string breakEven

                Layout.fillWidth: true
                // Set once, not bound: the fields write to the model themselves
                Component.onCompleted: { nameField.text = name; breakEvenField.text = breakEven; }

                QQC2.Label {
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 7
                    text: entry.symbol
                    textFormat: Text.PlainText
                    font.bold: true
                    elide: Text.ElideRight
                }
                QQC2.TextField {
                    id: nameField
                    Layout.fillWidth: true
                    maximumLength: page.nameLength
                    placeholderText: i18n("Name to show (optional)")
                    Accessible.name: entry.symbol + ", " + placeholderText
                    onTextEdited: { stockModel.setProperty(entry.index, "name", text); page.save(); }
                }
                QQC2.TextField {
                    id: breakEvenField
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 7
                    placeholderText: i18n("Break-even price")
                    Accessible.name: entry.symbol + ", " + placeholderText
                    inputMethodHints: Qt.ImhFormattedNumbersOnly
                    validator: RegularExpressionValidator { regularExpression: /[0-9]*[.,]?[0-9]*/ }
                    onTextEdited: { stockModel.setProperty(entry.index, "breakEven", text); page.save(); }
                }
                QQC2.ToolButton {
                    icon.name: "arrow-up"
                    text: i18n("Move up")
                    display: QQC2.AbstractButton.IconOnly
                    enabled: entry.index > 0
                    onClicked: { stockModel.move(entry.index, entry.index - 1, 1); page.save(); }
                }
                QQC2.ToolButton {
                    icon.name: "arrow-down"
                    text: i18n("Move down")
                    display: QQC2.AbstractButton.IconOnly
                    enabled: entry.index < stockModel.count - 1
                    onClicked: { stockModel.move(entry.index, entry.index + 1, 1); page.save(); }
                }
                QQC2.ToolButton {
                    icon.name: "edit-delete-remove"
                    text: i18n("Remove")
                    display: QQC2.AbstractButton.IconOnly
                    onClicked: page.remove(entry.index)
                }
            }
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
                readonly property var choices: Stocks.RANGES.map(r => r.key)
                Kirigami.FormData.label: i18n("Period:")
                model: choices.map(k => page.rangeNames[k])
                currentIndex: choices.indexOf(page.cfg_range)
                onActivated: index => {
                    page.cfg_range = choices[index];
                    currentIndex = Qt.binding(() => choices.indexOf(page.cfg_range));
                }
            }
            QQC2.ComboBox {
                id: changeOver
                implicitContentWidthPolicy: QQC2.ComboBox.WidestText
                Kirigami.FormData.label: i18n("Show change:")
                model: [i18n("Since the previous close"), i18n("Over the whole period")]
            }
            QQC2.CheckBox {
                id: showExchange
                Kirigami.FormData.label: i18n("Show:")
                text: i18n("Exchange, below the name")
            }
            QQC2.CheckBox {
                id: showCurrency
                text: i18n("Currency")
            }
            QQC2.CheckBox {
                id: colorChange
                Kirigami.FormData.label: i18n("Color:")
                text: i18n("Change, by rising or falling")
            }
            QQC2.CheckBox {
                id: colorBreakEven
                text: i18n("Price, by above or below break-even")
            }
            KQuickControls.ColorButton {
                id: risingColor
                Kirigami.FormData.label: i18n("Rising / above:")
                enabled: colorChange.checked || colorBreakEven.checked
                showAlphaChannel: false
            }
            KQuickControls.ColorButton {
                id: fallingColor
                Kirigami.FormData.label: i18n("Falling / below:")
                enabled: colorChange.checked || colorBreakEven.checked
                showAlphaChannel: false
            }
            QQC2.SpinBox {
                Kirigami.FormData.label: i18n("Update every (minutes):")
                from: 1
                to: 60
                value: Math.round(page.cfg_updateInterval / 60000)
                onValueModified: page.cfg_updateInterval = value * 60000
            }
            QQC2.Label {
                Layout.maximumWidth: Kirigami.Units.gridUnit * 20
                text: i18n("Prices come from Yahoo Finance and can be 15 minutes or more behind, depending on the exchange. While all markets are closed, updates are at most every 15 minutes. Enter break-even prices in the currency shown in the widget; GBp is pence.")
                wrapMode: Text.WordWrap
                font: Kirigami.Theme.smallFont
                opacity: 0.8
            }
        }
    }
}
