// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

// Each setting needs: an entry in config/main.xml, a cfg_<name> alias,
// a cfg_<name>Default property, and its name in settingKeys.
NeonConfigPage {
    id: page

    // EXAMPLE settings: replace with your own (keep updateInterval)
    settingKeys: ["showCpu", "showCpuGraph", "showProcs", "showProcsGraph", "cpuWarn", "cpuCrit", "updateInterval"]
    property alias cfg_showCpu: showCpu.checked
    property alias cfg_showCpuGraph: showCpuGraph.checked
    property alias cfg_showProcs: showProcs.checked
    property alias cfg_showProcsGraph: showProcsGraph.checked
    property alias cfg_cpuWarn: cpuLevels.warn
    property alias cfg_cpuCrit: cpuLevels.crit
    property alias cfg_updateInterval: updateInterval.value
    property var cfg_showCpuDefault
    property var cfg_showCpuGraphDefault
    property var cfg_showProcsDefault
    property var cfg_showProcsGraphDefault
    property var cfg_cpuWarnDefault
    property var cfg_cpuCritDefault
    property var cfg_updateIntervalDefault

    Kirigami.FormLayout {
        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Show on Widget")
        }
        QQC2.CheckBox {
            id: showCpu
            Kirigami.FormData.label: i18n("CPU:")
            text: i18n("Usage")
        }
        QQC2.CheckBox {
            id: showCpuGraph
            text: i18n("Usage history graph")
            enabled: showCpu.checked
            leftPadding: Kirigami.Units.gridUnit * 1.5
        }
        QQC2.CheckBox {
            id: showProcs
            Kirigami.FormData.label: i18n("Processes:")
            text: i18n("Count")
        }
        QQC2.CheckBox {
            id: showProcsGraph
            text: i18n("Count history graph")
            enabled: showProcs.checked
            leftPadding: Kirigami.Units.gridUnit * 1.5
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Alert Levels")
        }
        LevelPair {
            id: cpuLevels
            Kirigami.FormData.label: i18n("CPU usage:")
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Updates")
        }
        QQC2.SpinBox {
            id: updateInterval
            Kirigami.FormData.label: i18n("Update every (ms):")
            from: 250
            to: 60000
            stepSize: 250
        }
    }
}
