// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "metrics.js" as Metrics

PlasmoidItem {
    id: root

    readonly property var cfg: Plasmoid.configuration

    // ---------- views (from shared/ui) ----------
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground | PlasmaCore.Types.ConfigurableBackground
    preferredRepresentation: neon.inPanel ? compactRepresentation : fullRepresentation
    compactRepresentation: NeonPanelView { host: neon }
    fullRepresentation: NeonMetricView { host: neon }
    toolTipMainText: Plasmoid.title
    toolTipSubText: neon.summary
    toolTipTextFormat: Text.PlainText

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Open KWallet")
            icon.name: "wallet-open"
            visible: credentials.problem !== ""
            onTriggered: credentials.load()
        }
    ]

    // ---------- metrics ----------
    readonly property var queries: pihole.stats?.queries
    readonly property var clients: pihole.stats?.clients
    readonly property var gravity: pihole.stats?.gravity
    readonly property real rate: (queries?.frequency ?? NaN) * 60      // per minute
    property real ratePeak: 0
    onRateChanged: if (rate > ratePeak) ratePeak = rate

    readonly property string mode: pihole.blocking?.blocking ?? ""
    readonly property bool blockingOff: mode !== "" && mode !== "enabled"
    readonly property string stateDetail: {
        const seconds = pihole.blocking?.timer;
        if (typeof seconds === "number")
            return blockingOff ? i18n("BACK ON IN %1", duration(seconds)) : i18n("OFF IN %1", duration(seconds));
        return blockingOff ? i18n("NOT BLOCKING") : pihole.lastBlocked ? i18nc("last blocked domain", "LAST %1", pihole.lastBlocked) : "";
    }

    // Pi-hole's 10-minute slots, joined into half hours and converted to queries per minute.
    // The slot still being filled is left out, or the graph would always end in a dip.
    readonly property real historySlot: 1800
    readonly property var historyPoints: {
        const done = pihole.history.filter(s => s.timestamp + 300 <= Date.now() / 1000);
        const points = [];
        for (let i = done.length; i >= 3; i -= 3) {
            const slots = done.slice(i - 3, i);
            const perMinute = key => slots.reduce((sum, s) => sum + s[key], 0) / 30;
            points.unshift({ time: slots[1].timestamp, line: perMinute("total"), bar: perMinute("blocked") });
        }
        return points;
    }

    function count(n) { return Number(n).toLocaleString(Qt.locale(), "f", 0); }
    // 1234567 -> 1.23M
    function shortCount(n) {
        return n >= 1e6 ? (n / 1e6).toFixed(2) + "M" : n >= 1e4 ? Math.round(n / 1e3) + "K" : String(n);
    }
    function duration(seconds) {
        const s = Math.max(0, Math.round(seconds));
        const mm = Math.floor(s / 60) % 60, ss = String(s % 60).padStart(2, "0");
        return s >= 3600 ? Math.floor(s / 3600) + ":" + String(mm).padStart(2, "0") + ":" + ss : mm + ":" + ss;
    }
    function age(unixTime) {
        const hours = Math.max(0, Date.now() / 1000 - unixTime) / 3600;
        return hours < 1 ? "<1H" : hours < 48 ? Math.floor(hours) + "H" : Math.floor(hours / 24) + "D";
    }

    // Totals cover the last 24 hours, like on Pi-hole's own dashboard
    function readMetrics() {
        const q = queries, c = clients, g = gravity;
        const waiting = q ? "" : i18n("CONNECTING…");
        const on = i18nc("blocking, max 4 letters", "ON"), off = i18nc("blocking, max 4 letters", "OFF");
        const share = part => q ? (q.total > 0 ? part / q.total * 100 : 0) : NaN;
        const percent = v => isNaN(v) ? "--%" : v.toFixed(1) + "%";
        const blockedShare = share(q?.blocked), cachedShare = share(q?.cached);
        return {
            status: {
                value: mode === "" ? "--" : mode === "enabled" ? on : mode === "disabled" ? off : "ERR",
                detail: waiting || stateDetail,
                options: [on, off],
                warn: blockingOff, crit: mode === "failed"
            },
            rate: {
                value: isNaN(rate) ? "--/min" : rate.toFixed(rate < 10 ? 1 : 0) + "/min",
                detail: waiting || i18n("PEAK %1", ratePeak.toFixed(ratePeak < 10 ? 1 : 0)),
                number: rate, max: neon.niceCeil(Math.max(10, ratePeak))
            },
            blocked: {
                value: percent(blockedShare), number: blockedShare,
                detail: waiting || count(q.blocked) + " / " + count(q.total)
            },
            cached: {
                value: percent(cachedShare), number: cachedShare,
                detail: waiting || count(q.cached) + " / " + count(q.total)
            },
            history: {
                chart: { points: historyPoints, slot: historySlot, hours: 24, lineTitle: i18n("QUERIES/MIN"), barTitle: i18n("BLOCKED") }
            },
            clients: {
                value: c ? String(c.active) : "--", number: c?.active, max: Math.max(1, c?.total ?? 1),
                detail: waiting || i18nc("of the known clients", "OF %1 KNOWN", c.total)
            },
            gravity: {
                value: g ? shortCount(g.domains_being_blocked) : "--",
                digits: g ? count(g.domains_being_blocked) : "",
                detail: waiting || (g.last_update > 0 ? i18nc("of the blocklist", "AGE %1", age(g.last_update)) : "")
            }
        };
    }

    NeonCore {
        id: neon
        widget: root
        title: "NET.PIHOLE"
        offlineText: say(credentials.problem || pihole.problem)
        statusText: offlineText ? i18n("OFFLINE") : (!pihole.stats ? i18n("CONNECTING…") : root.blockingOff ? i18n("BLOCKING OFF")
                    : i18n("LIVE") + " // " + (updateInterval / 1000).toFixed(updateInterval % 1000 ? 1 : 0) + "s")
        metricInfo: Metrics.list
        shown: ({
            status: root.cfg.showStatus, rate: root.cfg.showRate, blocked: root.cfg.showBlocked,
            cached: root.cfg.showCached, history: root.cfg.showHistory, clients: root.cfg.showClients, gravity: root.cfg.showGravity
        })
        graphed: ({ rate: root.cfg.showRateGraph })
        readMetrics: root.readMetrics
    }

    PiholeLogin {
        id: credentials
        cfg: root.cfg
        onProblemChanged: neon.refresh()
    }
    PiholeSource {
        id: pihole
        address: root.cfg.address
        password: credentials.password
        active: credentials.ready
        interval: neon.updateInterval
        wantLastBlocked: root.cfg.showStatus && root.cfg.showLastBlocked
        wantHistory: root.cfg.showHistory
        onApiChanged: root.ratePeak = 0
        onUpdated: neon.refresh()
    }
}
