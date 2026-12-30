// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: i18n("Metrics")
        icon: "utilities-system-monitor"
        source: "configMetrics.qml"
    }
    ConfigCategory {
        name: i18n("Order")
        icon: "view-sort"
        source: "configOrder.qml"
    }
    ConfigCategory {
        name: i18n("Appearance")
        icon: "preferences-desktop-color"
        source: "configAppearance.qml"
    }
}
