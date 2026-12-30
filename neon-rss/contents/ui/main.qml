// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root

    readonly property var cfg: Plasmoid.configuration

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground | PlasmaCore.Types.ConfigurableBackground
    preferredRepresentation: neon.inPanel ? compactRepresentation : fullRepresentation
    compactRepresentation: TickerPanel { host: neon; ticker: settings; source: rss }
    fullRepresentation: TickerView { host: neon; ticker: settings; source: rss }
    toolTipMainText: Plasmoid.title
    toolTipSubText: neon.offlineText ? neon.noSignal
                    : rss.feeds.map(f => f.name + ": " + (neon.say(f.error) || f.items.length)).join("\n")
    toolTipTextFormat: Text.PlainText

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Refresh Feeds")
            icon.name: "view-refresh"
            enabled: rss.wanted.length > 0
            onTriggered: rss.refresh()
        }
    ]

    // What the ticker views need besides the appearance settings in NeonCore
    QtObject {
        id: settings
        readonly property int order: root.cfg.order              // see playlist.js
        readonly property int motion: root.cfg.motion            // 0 = scroll, 1 = one at a time
        readonly property int speed: root.cfg.speed              // text heights per second
        readonly property int dwell: root.cfg.dwell              // s
        readonly property bool smooth: root.cfg.smooth
        readonly property bool pauseOnHover: root.cfg.pauseOnHover
        readonly property bool showSource: root.cfg.showSource
        readonly property bool showAge: root.cfg.showAge
        readonly property bool showList: root.cfg.showList
        readonly property int panelWidth: root.cfg.panelWidth
        property double now: Date.now()                          // for the ages

        // fetch.py only lets web addresses through; checked here again since
        // opening any other kind could start programs
        function open(link) {
            if (/^https?:\/\//i.test(link))
                Qt.openUrlExternally(link);
        }
        function configure() { Plasmoid.internalAction("configure").trigger(); }
    }
    Timer {
        interval: 60000
        repeat: true
        running: true
        onTriggered: settings.now = Date.now()
    }

    NeonCore {
        id: neon
        widget: root
        title: "NWS.RSS"
        offlineText: say(rss.wanted.length === 0 ? "NO_FEEDS" : rss.problem)
        statusText: {
            const total = rss.feeds.length;
            if (offlineText)
                return i18n("OFFLINE");
            if (rss.count === 0)
                return i18n("CONNECTING…");
            if (rss.working === 0)
                return i18nc("old data", "STALE") + " // " + Qt.formatTime(new Date(rss.updatedAt), "HH:mm");
            return i18n("LIVE") + " // " + (rss.working < total ? rss.working + "/" : "") + total + " SRC";
        }
    }

    FeedSource {
        id: rss
        feedLines: root.cfg.feeds
        perFeed: root.cfg.perFeed
        interval: neon.updateInterval
        onFeedsChanged: settings.now = Date.now()
    }
}
