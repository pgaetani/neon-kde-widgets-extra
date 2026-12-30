// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Panel view: just the spectrum. Click opens the full view.
MouseArea {
    id: compact

    required property var host           // the NeonCore
    required property var look           // drawing settings, see main.qml
    required property var source         // the AudioSource
    readonly property bool vertical: host.vertical
    readonly property real pixelSize: vertical ? width * 0.2 : height * 0.42
    readonly property real room: vertical ? width - Kirigami.Units.smallSpacing * 2 : Infinity
    readonly property bool offline: host.offlineText !== ""
    // Sideways only makes sense along a vertical panel
    readonly property int side: !vertical && look.side >= 2 ? 0 : look.side

    Layout.minimumWidth: vertical ? 0 : offline ? stat.implicitWidth + Kirigami.Units.smallSpacing * 2 : look.panelWidth
    Layout.maximumWidth: vertical ? Infinity : Layout.minimumWidth
    Layout.minimumHeight: !vertical ? 0 : side >= 2 && !offline ? look.panelWidth : width * 0.7
    Layout.maximumHeight: vertical ? Layout.minimumHeight : Infinity
    onClicked: host.togglePopup()
    Accessible.role: Accessible.Button
    Accessible.name: host.spokenText
    Accessible.onPressAction: host.togglePopup()

    Turned {
        visible: !compact.offline
        anchors.fill: parent
        anchors.margins: Math.round(Kirigami.Units.smallSpacing / 2)
        side: compact.side

        Spectrum {
            anchors.fill: parent
            host: compact.host
            source: compact.source
            layout: compact.look.layout === 2 ? 0 : compact.look.layout      // too small for a ring
            coloring: compact.look.coloring
            showPeaks: compact.look.showPeaks
            u: Math.max(4, height / 6)
        }
    }
    CompactStat {
        id: stat
        visible: compact.offline
        anchors.centerIn: parent
        label: "AUDIO"
        valueText: i18n("NO SIGNAL")
        warn: true
        primary: compact.host.primary; accent: compact.host.accent; warning: compact.host.warning
        fontFamily: compact.host.fontFamily
        pixelSize: compact.pixelSize; room: compact.room
    }
}
