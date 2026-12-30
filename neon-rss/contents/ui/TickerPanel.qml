// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Panel view: the ticker itself in a horizontal panel, the number of headlines in
// a vertical one. Click opens the full view, middle click the headline's article.
MouseArea {
    id: compact

    required property var host           // the NeonCore
    required property var ticker
    required property var source         // the FeedSource
    readonly property bool vertical: host.vertical
    readonly property real pixelSize: vertical ? width * 0.2 : height * 0.42
    readonly property real room: vertical ? width - Kirigami.Units.smallSpacing * 2 : Infinity
    readonly property bool showStrip: !vertical && source.count > 0

    Layout.minimumWidth: vertical ? 0 : showStrip ? ticker.panelWidth : stat.implicitWidth + Kirigami.Units.smallSpacing * 2
    Layout.maximumWidth: vertical ? Infinity : Layout.minimumWidth
    Layout.minimumHeight: vertical ? stat.implicitHeight + Kirigami.Units.smallSpacing * 2 : 0
    onClicked: host.togglePopup()
    Accessible.role: Accessible.Button
    Accessible.name: host.spokenText
    Accessible.onPressAction: host.togglePopup()

    TickerStrip {
        visible: compact.showStrip
        anchors.fill: parent
        anchors.leftMargin: Kirigami.Units.smallSpacing
        anchors.rightMargin: Kirigami.Units.smallSpacing
        host: compact.host
        ticker: compact.ticker
        feeds: compact.source.feeds
        pixelSize: compact.pixelSize
        openButton: Qt.MiddleButton
    }
    CompactStat {
        id: stat
        visible: !compact.showStrip
        anchors.centerIn: parent
        label: "RSS"
        valueText: compact.host.offlineText ? i18n("NO SIGNAL") : compact.source.count || "…"
        warn: compact.host.offlineText !== ""
        primary: compact.host.primary; accent: compact.host.accent; warning: compact.host.warning
        fontFamily: compact.host.fontFamily
        pixelSize: compact.pixelSize; room: compact.room
    }
}
