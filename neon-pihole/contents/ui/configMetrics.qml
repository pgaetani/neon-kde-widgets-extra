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

NeonConfigPage {
    id: page

    settingKeys: ["address", "password", "showStatus", "showLastBlocked", "showRate", "showRateGraph", "showBlocked", "showHistory", "showCached", "showClients", "showGravity", "updateInterval"]
    property alias cfg_address: address.text
    property alias cfg_password: password.text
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
        }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 20
            text: i18n("Needs Pi-hole 6. Create an app password in Pi-hole's web interface settings rather than using your login password: it is saved unencrypted in Plasma's settings. Leave empty if your Pi-hole has no password.")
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
