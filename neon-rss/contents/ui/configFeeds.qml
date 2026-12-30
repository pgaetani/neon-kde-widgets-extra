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
import "playlist.js" as Playlist

NeonConfigPage {
    id: page

    settingKeys: ["feeds", "perFeed", "updateInterval"]
    property var cfg_feeds: []
    property alias cfg_perFeed: perFeed.value
    property int cfg_updateInterval
    property var cfg_feedsDefault
    property var cfg_perFeedDefault
    property var cfg_updateIntervalDefault

    property bool saving: false

    function load() {
        feedModel.clear();
        for (const line of cfg_feeds ?? [])
            feedModel.append(Playlist.parseFeed(line));
        if (feedModel.count === 0)
            feedModel.append({ url: "", name: "" });
    }
    // Not in the button itself: removing its row ends the button's code there and then
    function remove(index) {
        feedModel.remove(index);
        save();
    }
    function save() {
        const lines = [];
        for (let i = 0; i < feedModel.count; i++) {
            const feed = feedModel.get(i);
            let url = feed.url.trim().replace(/\s/g, "%20").replace(/^feed:(\/\/)?(?=https?:)/i, "").replace(/^feed:/i, "http:");
            if (url && !/^\w+:\/\//.test(url))
                url = "https://" + url;
            if (url)
                lines.push((url + " " + feed.name.trim()).trim());
        }
        saving = true;
        cfg_feeds = lines;
        saving = false;
    }
    onCfg_feedsChanged: if (!saving) load()
    Component.onCompleted: load()

    ListModel { id: feedModel }

    ColumnLayout {
        spacing: Kirigami.Units.smallSpacing

        QQC2.Label {
            Layout.fillWidth: true
            text: i18n("RSS or Atom addresses. The name is optional: without one, the feed's own title is shown.")
            wrapMode: Text.WordWrap
        }

        Repeater {
            model: feedModel
            RowLayout {
                id: entry
                required property int index
                required property string url
                required property string name

                // Set once, not bound: the fields write to the model themselves
                Component.onCompleted: { urlField.text = url; nameField.text = name; }

                QQC2.TextField {
                    id: urlField
                    Layout.fillWidth: true
                    placeholderText: "https://example.org/feed.xml"
                    Accessible.name: i18n("Address")
                    inputMethodHints: Qt.ImhUrlCharactersOnly
                    onTextEdited: { feedModel.setProperty(entry.index, "url", text); page.save(); }
                }
                QQC2.TextField {
                    id: nameField
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 8
                    placeholderText: i18n("Name")
                    Accessible.name: placeholderText
                    onTextEdited: { feedModel.setProperty(entry.index, "name", text); page.save(); }
                }
                QQC2.ToolButton {
                    icon.name: "arrow-up"
                    text: i18n("Move up")
                    display: QQC2.AbstractButton.IconOnly
                    enabled: entry.index > 0
                    onClicked: { feedModel.move(entry.index, entry.index - 1, 1); page.save(); }
                }
                QQC2.ToolButton {
                    icon.name: "arrow-down"
                    text: i18n("Move down")
                    display: QQC2.AbstractButton.IconOnly
                    enabled: entry.index < feedModel.count - 1
                    onClicked: { feedModel.move(entry.index, entry.index + 1, 1); page.save(); }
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
            text: i18n("Add Feed")
            icon.name: "list-add"
            onClicked: feedModel.append({ url: "", name: "" })
        }

        Kirigami.FormLayout {
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.largeSpacing
            QQC2.SpinBox {
                id: perFeed
                Kirigami.FormData.label: i18n("Headlines per feed:")
                from: 1
                to: 50
            }
            QQC2.SpinBox {
                Kirigami.FormData.label: i18n("Update every (minutes):")
                from: 5
                to: 1440
                stepSize: 5
                value: Math.round(page.cfg_updateInterval / 60000)
                onValueModified: page.cfg_updateInterval = value * 60000
            }
        }
    }
}
