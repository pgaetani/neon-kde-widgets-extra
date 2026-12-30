// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

NeonConfigPage {
    id: page

    settingKeys: ["order", "motion", "speed", "dwell", "smooth", "pauseOnHover", "showSource", "showAge", "showList", "panelWidth"]
    property alias cfg_order: order.currentIndex
    property alias cfg_motion: motion.currentIndex
    property alias cfg_speed: speed.value
    property alias cfg_dwell: dwell.value
    property alias cfg_smooth: smooth.checked
    property alias cfg_pauseOnHover: pauseOnHover.checked
    property alias cfg_showSource: showSource.checked
    property alias cfg_showAge: showAge.checked
    property alias cfg_showList: showList.checked
    property alias cfg_panelWidth: panelWidth.value
    property var cfg_orderDefault
    property var cfg_motionDefault
    property var cfg_speedDefault
    property var cfg_dwellDefault
    property var cfg_smoothDefault
    property var cfg_pauseOnHoverDefault
    property var cfg_showSourceDefault
    property var cfg_showAgeDefault
    property var cfg_showListDefault
    property var cfg_panelWidthDefault

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: order
            Kirigami.FormData.label: i18n("Order:")
            // Same order as in playlist.js
            model: [i18n("Random"), i18n("In sequence, alternating between feeds"),
                    i18n("In sequence, one feed after the other"), i18n("Newest first")]
        }
        QQC2.ComboBox {
            id: motion
            Kirigami.FormData.label: i18n("Movement:")
            model: [i18n("Scroll continuously"), i18n("One headline at a time")]
        }
        QQC2.Slider {
            id: speed
            Kirigami.FormData.label: i18n("Scroll speed:")
            Layout.preferredWidth: Kirigami.Units.gridUnit * 10
            from: 1
            to: 15
            stepSize: 1
        }
        QQC2.SpinBox {
            id: dwell
            Kirigami.FormData.label: i18n("Show each for (seconds):")
            enabled: motion.currentIndex === 1
            from: 2
            to: 60
        }
        QQC2.CheckBox {
            id: smooth
            text: i18n("Smoothest scrolling (uses more power)")
            enabled: motion.currentIndex === 0
        }
        QQC2.CheckBox {
            id: pauseOnHover
            text: i18n("Pause under the mouse pointer")
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox {
            id: showSource
            Kirigami.FormData.label: i18n("Show:")
            text: i18n("Feed name")
        }
        QQC2.CheckBox {
            id: showAge
            text: i18n("Age")
        }
        QQC2.CheckBox {
            id: showList
            text: i18n("List of the latest headlines, if there's room")
        }
        QQC2.SpinBox {
            id: panelWidth
            Kirigami.FormData.label: i18n("Width in a panel (pixels):")
            from: 100
            to: 4000
            stepSize: 50
        }
    }
}
