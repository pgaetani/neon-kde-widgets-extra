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
import "uptime.js" as Uptime

NeonConfigPage {
    id: page

    settingKeys: ["services", "period", "downFirst", "upColor", "timeout", "anyCertificate", "updateInterval"]
    property var cfg_services: []
    property string cfg_period
    property alias cfg_downFirst: downFirst.checked
    property alias cfg_upColor: upColor.color
    property alias cfg_timeout: timeout.value
    property alias cfg_anyCertificate: anyCertificate.checked
    property int cfg_updateInterval
    property var cfg_servicesDefault
    property var cfg_periodDefault
    property var cfg_downFirstDefault
    property var cfg_upColorDefault
    property var cfg_timeoutDefault
    property var cfg_anyCertificateDefault
    property var cfg_updateIntervalDefault

    readonly property var periodNames: ({
        "3h": i18n("3 hours"), "24h": i18n("24 hours"), "7d": i18n("7 days"), "30d": i18n("30 days")
    })
    property bool saving: false

    function load() {
        serviceModel.clear();
        for (const line of cfg_services ?? [])
            serviceModel.append(Uptime.parseLine(line));
        if (serviceModel.count === 0)
            serviceModel.append({ address: "", name: "" });
    }
    // Not in the button itself: removing its row ends the button's code there and then
    function remove(index) {
        serviceModel.remove(index);
        save();
    }
    function save() {
        const lines = [];
        for (let i = 0; i < serviceModel.count; i++) {
            const s = serviceModel.get(i);
            const address = s.address.trim().replace(/\s/g, "%20");
            if (address)
                lines.push((address + " " + s.name.trim()).trim());
        }
        saving = true;
        cfg_services = lines;
        saving = false;
    }
    onCfg_servicesChanged: if (!saving) load()
    Component.onCompleted: load()

    ListModel { id: serviceModel }

    ColumnLayout {
        spacing: Kirigami.Units.smallSpacing

        QQC2.Label {
            Layout.fillWidth: true
            text: i18n("The address decides how a service is checked: a web address such as https://example.org by loading it, example.org:22 by connecting to that port, and just a name or IP address by ping.")
            wrapMode: Text.WordWrap
        }

        Repeater {
            model: serviceModel
            RowLayout {
                id: entry
                required property int index
                required property string address
                required property string name

                // Set once, not bound: the fields write to the model themselves
                Component.onCompleted: { addressField.text = address; nameField.text = name; }

                QQC2.TextField {
                    id: addressField
                    Layout.fillWidth: true
                    placeholderText: "https://example.org"
                    Accessible.name: i18n("Address")
                    inputMethodHints: Qt.ImhUrlCharactersOnly
                    onTextEdited: { serviceModel.setProperty(entry.index, "address", text); page.save(); }
                }
                QQC2.Label {
                    readonly property var parsed: Uptime.parseAddress(entry.address)
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 3
                    horizontalAlignment: Text.AlignHCenter
                    text: entry.address.trim() === "" ? "" : parsed ? parsed.kind : i18n("Invalid")
                    color: parsed ? Kirigami.Theme.textColor : Kirigami.Theme.negativeTextColor
                }
                QQC2.TextField {
                    id: nameField
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 8
                    maximumLength: 40
                    placeholderText: i18n("Name (optional)")
                    Accessible.name: placeholderText
                    onTextEdited: { serviceModel.setProperty(entry.index, "name", text); page.save(); }
                }
                QQC2.ToolButton {
                    icon.name: "arrow-up"
                    text: i18n("Move up")
                    display: QQC2.AbstractButton.IconOnly
                    enabled: entry.index > 0
                    onClicked: { serviceModel.move(entry.index, entry.index - 1, 1); page.save(); }
                }
                QQC2.ToolButton {
                    icon.name: "arrow-down"
                    text: i18n("Move down")
                    display: QQC2.AbstractButton.IconOnly
                    enabled: entry.index < serviceModel.count - 1
                    onClicked: { serviceModel.move(entry.index, entry.index + 1, 1); page.save(); }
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
            text: i18n("Add Service")
            icon.name: "list-add"
            onClicked: serviceModel.append({ address: "", name: "" })
        }

        Kirigami.FormLayout {
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.largeSpacing
            QQC2.ComboBox {
                Kirigami.FormData.label: i18n("History shown:")
                model: Uptime.PERIODS.map(p => page.periodNames[p])
                currentIndex: Uptime.PERIODS.indexOf(page.cfg_period)
                onActivated: index => {
                    page.cfg_period = Uptime.PERIODS[index];
                    currentIndex = Qt.binding(() => Uptime.PERIODS.indexOf(page.cfg_period));
                }
            }
            QQC2.CheckBox {
                id: downFirst
                Kirigami.FormData.label: i18n("Order:")
                text: i18n("Services that are down first")
            }
            KQuickControls.ColorButton {
                id: upColor
                Kirigami.FormData.label: i18n("Color for up:")
                showAlphaChannel: false
            }
            QQC2.SpinBox {
                Kirigami.FormData.label: i18n("Check every (seconds):")
                from: 15
                to: 3600
                stepSize: 15
                editable: true
                value: Math.round(page.cfg_updateInterval / 1000)
                onValueModified: page.cfg_updateInterval = value * 1000
            }
            QQC2.SpinBox {
                id: timeout
                Kirigami.FormData.label: i18n("Wait for an answer (seconds):")
                from: 1
                to: 20
            }
            QQC2.CheckBox {
                id: anyCertificate
                Kirigami.FormData.label: i18n("HTTPS:")
                text: i18n("Accept self-signed and expired certificates")
            }
            QQC2.Label {
                Layout.maximumWidth: Kirigami.Units.gridUnit * 20
                text: i18n("A service counts as down after two failed tries in a row. Checks only run while this computer is on, and don't count while it has no network. Addresses are stored unencrypted, so don't use ones with a password or key in them.")
                wrapMode: Text.WordWrap
                font: Kirigami.Theme.smallFont
                opacity: 0.8
            }
        }
    }
}
