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
import "pihole.js" as Pihole

NeonConfigPage {
    id: page

    settingKeys: ["address", "password", "passwordInSettings", "passwordSaved", "showStatus", "showLastBlocked", "showRate", "showRateGraph", "showBlocked", "showHistory", "showCached", "showClients", "showGravity", "updateInterval"]
    property alias cfg_address: address.text
    property string cfg_password
    property alias cfg_passwordInSettings: inSettings.checked
    property int cfg_passwordSaved
    property alias cfg_showStatus: showStatus.checked
    property alias cfg_showLastBlocked: showLastBlocked.checked
    property alias cfg_showRate: showRate.checked
    property alias cfg_showRateGraph: showRateGraph.checked
    property alias cfg_showBlocked: showBlocked.checked
    property alias cfg_showHistory: showHistory.checked
    property alias cfg_showCached: showCached.checked
    property alias cfg_showClients: showClients.checked
    property alias cfg_showGravity: showGravity.checked
    property alias cfg_updateInterval: updateInterval.value
    property var cfg_addressDefault
    property var cfg_passwordDefault
    property var cfg_passwordInSettingsDefault
    property var cfg_passwordSavedDefault
    property var cfg_showStatusDefault
    property var cfg_showLastBlockedDefault
    property var cfg_showRateDefault
    property var cfg_showRateGraphDefault
    property var cfg_showBlockedDefault
    property var cfg_showHistoryDefault
    property var cfg_showCachedDefault
    property var cfg_showClientsDefault
    property var cfg_showGravityDefault
    property var cfg_updateIntervalDefault

    // ---------- password ----------
    signal configurationChanged()        // tells Plasma that there's something to apply
    property string storedFor: ""        // address the password in the field belongs to
    property bool edited: false
    property bool failed: false          // not saved, KWallet wasn't open
    readonly property alias store: vault

    PasswordStore { id: vault }

    Component.onCompleted: {
        storedFor = Pihole.apiOf(cfg_address);
        password.text = cfg_password;
        if (cfg_password === "" && cfg_passwordSaved !== 0) {
            vault.read(storedFor, text => {
                if (page && !edited)
                    password.text = text ?? "";
            });
        }
    }

    // Plasma calls this when the user applies the settings, before it saves the cfg_ properties
    function saveConfig() {
        const key = Pihole.apiOf(cfg_address);
        failed = false;
        if (inSettings.checked) {
            if (cfg_passwordSaved !== 0 && vault.handle >= 0)
                vault.remove(storedFor);
            cfg_password = password.text;
            cfg_passwordSaved = 0;
        } else if (edited || key !== storedFor || cfg_password !== "") {
            if (password.text === "") {
                // Empty without an edit means that KWallet wouldn't open: leave it alone
                if (edited) {
                    if (vault.handle >= 0)
                        vault.remove(storedFor);
                    cfg_passwordSaved = 0;
                }
                cfg_password = "";
            } else if (vault.handle >= 0) {
                vault.write(key, password.text);
                cfg_password = "";
                // A different number each time, so that the widget notices
                cfg_passwordSaved = Math.max(cfg_passwordSaved + 1, Math.floor(Date.now() / 1000));
            } else {
                failed = true;
                return;
            }
        }
        storedFor = key;
        edited = false;
    }
    function resetToDefaults() {
        for (const k of settingKeys)
            page["cfg_" + k] = page["cfg_" + k + "Default"];
        password.text = "";
        edited = true;
    }

    Kirigami.FormLayout {
        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Connection")
        }
        QQC2.TextField {
            id: address
            Kirigami.FormData.label: i18n("Pi-hole address:")
            placeholderText: "http://pi.hole"
        }
        Kirigami.PasswordField {
            id: password
            Kirigami.FormData.label: i18n("App password:")
            onTextEdited: {
                page.edited = true;
                page.configurationChanged();
            }
            // Opened before it's needed: with OK, this page is gone right after saving
            onActiveFocusChanged: {
                if (activeFocus && !inSettings.checked && !vault.opening)
                    vault.open(() => {});
            }
        }
        QQC2.CheckBox {
            id: inSettings
            text: i18n("Keep it unencrypted in Plasma's settings instead of in KWallet")
        }
        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: !inSettings.checked && (page.failed || vault.refused || !vault.wallet)
            type: Kirigami.MessageType.Warning
            text: page.failed ? i18n("The password isn't saved, because KWallet isn't open. Click the password field to open it, and apply again.")
                              : i18n("KWallet isn't available, so the password can't be saved there.")
        }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 20
            text: i18n("Needs Pi-hole 6. Create an app password in Pi-hole's web interface settings rather than using your login password. Leave empty if your Pi-hole has no password.")
            wrapMode: Text.WordWrap
            font: Kirigami.Theme.smallFont
            opacity: 0.8
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Show on Widget")
        }
        QQC2.CheckBox {
            id: showStatus
            Kirigami.FormData.label: i18n("Status:")
            text: i18n("Blocking status")
        }
        QQC2.CheckBox {
            id: showLastBlocked
            text: i18n("Last blocked domain")
            enabled: showStatus.checked
            leftPadding: Kirigami.Units.gridUnit * 1.5
        }
        QQC2.CheckBox {
            id: showRate
            Kirigami.FormData.label: i18n("Queries:")
            text: i18n("Queries per minute")
        }
        QQC2.CheckBox {
            id: showRateGraph
            text: i18n("Live graph")
            enabled: showRate.checked
            leftPadding: Kirigami.Units.gridUnit * 1.5
        }
        QQC2.CheckBox {
            id: showBlocked
            text: i18n("Blocked queries")
        }
        QQC2.CheckBox {
            id: showCached
            text: i18n("Answered from cache")
        }
        QQC2.CheckBox {
            id: showHistory
            text: i18n("24-hour graph of all and blocked queries")
        }
        QQC2.CheckBox {
            id: showClients
            Kirigami.FormData.label: i18n("Network:")
            text: i18n("Active clients")
        }
        QQC2.CheckBox {
            id: showGravity
            Kirigami.FormData.label: i18n("Blocklist:")
            text: i18n("Number of domains")
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Updates")
        }
        QQC2.SpinBox {
            id: updateInterval
            Kirigami.FormData.label: i18n("Update every (ms):")
            from: 1000
            to: 60000
            stepSize: 1000
        }
    }
}
