// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import "uptime.js" as Uptime

// Desktop / popup view: every service with its response time, uptime and a graph of
// blocks, one per part of the period. With little height the rows leave out the line
// below the graph first, and then the graph; if that's not enough, the list scrolls.
Item {
    id: full

    required property var host           // the NeonCore
    required property var monitor

    readonly property real gu: Kirigami.Units.gridUnit
    readonly property bool offline: host.offlineText !== ""
    readonly property int count: monitor.list.length
    // Smaller text rather than rows without a graph, down to a size that's still easy to read
    readonly property real u: Math.max(gu * 0.6, Math.min(gu * 1.1, width / 26,
                                                          Math.max(gu * 0.7, height / (count * 5 + 5))))

    FontMetrics {
        id: fm
        font.family: full.host.fontFamily
        font.pixelSize: 100
    }
    readonly property real lineF: Math.max(1, fm.height / 100)
    readonly property real charF: fm.advanceWidth("0") / 100

    readonly property int textSize: Math.round(u)
    readonly property int smallSize: Math.round(u * 0.75)
    readonly property bool headerShown: host.headerEnabled && height >= gu * 5

    // ---- height of a row and what's in it ----
    readonly property real gap: Math.round(u * 0.9)
    readonly property real lineSpace: Math.round(u * 0.25)
    readonly property real nameHeight: Math.ceil(textSize * lineF)
    readonly property real detailHeight: Math.ceil(smallSize * lineF)
    readonly property real minBar: Math.round(u * 0.9)
    readonly property real room: (area.height + gap) / Math.max(1, count) - gap
    readonly property bool barsShown: room >= nameHeight + lineSpace + minBar
    readonly property bool detailsShown: room >= nameHeight + minBar + detailHeight + lineSpace * 2
    readonly property real barHeight: Math.max(minBar, Math.min(Math.round(u * 2.4),
        Math.floor(room - nameHeight - lineSpace - (detailsShown ? detailHeight + lineSpace : 0))))
    readonly property bool timeShown: width >= u * 19

    Layout.preferredWidth: gu * 24
    Layout.preferredHeight: gu * 18
    Layout.minimumWidth: gu * 9
    Layout.minimumHeight: gu * 3

    function stateColor(up) {
        return up === true ? monitor.upColor : up === false ? host.critical : host.withAlpha(host.primary, 0.4);
    }
    // How much of a block is colored as down. At least a quarter if anything failed,
    // or a short outage in a long period would be invisible.
    function downShare(bar) {
        const [checks, ups] = bar;
        return ups === checks ? 0 : ups === 0 ? 1 : Math.max(0.25, 1 - ups / checks);
    }
    function timeText(time) {
        const date = new Date(time * 1000);
        return monitor.period === "3h" || monitor.period === "24h" ? Qt.formatTime(date, "HH:mm")
             : monitor.period === "7d" ? date.toLocaleString(Qt.locale(), "ddd HH:mm").toUpperCase()
             : date.toLocaleString(Qt.locale(), "d MMM").toUpperCase();
    }

    component Label: Text {
        textFormat: Text.PlainText
        font.family: full.host.fontFamily
        font.features: { "tnum": 1 }
        font.pixelSize: full.textSize
        color: full.host.primary
    }

    NeonFrame {
        anchors.fill: parent
        host: full.host
        u: full.u

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: full.u * 0.9
            spacing: full.u * 0.6

            NeonHeader {
                visible: full.headerShown
                host: full.host
                u: full.u
                status: full.host.statusText + (full.offline || full.monitor.checkedAt === 0 || full.width < full.u * 22 ? ""
                        : " // " + full.monitor.ago(full.monitor.checkedAt))
            }

            NeonNoSignal {
                visible: full.offline
                host: full.host
                maxU: full.gu * 1.5
            }

            Flickable {
                id: area
                visible: !full.offline
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: rows.height
                interactive: contentHeight > height + 1
                boundsBehavior: Flickable.StopAtBounds
                clip: true

                Column {
                    id: rows
                    width: parent.width
                    spacing: full.gap

                    Repeater {
                        // A number, so that rows are updated instead of rebuilt
                        model: full.count
                        PlasmaCore.ToolTipArea {
                            id: row
                            required property int index
                            readonly property var s: full.monitor.list[index] ?? ({ name: "", kind: "", target: "", bars: [] })
                            readonly property color tone: full.stateColor(s.up)
                            readonly property bool web: s.kind === "HTTP"

                            // ---- the graph ----
                            // Blocks are joined when they would get too thin to see
                            readonly property int joined: Math.max(1, Math.ceil(s.bars.length * 4 / Math.max(1, width)))
                            readonly property var bars: Uptime.mergeBars(s.bars, joined)
                            readonly property var pointed: barHover.hovered && bars.length > 0
                                ? bars[Math.max(0, Math.min(bars.length - 1, Math.floor(barHover.point.position.x / width * bars.length)))] : null
                            readonly property string pointedText: {
                                if (!pointed)
                                    return "";
                                // Counted from the end: with joined blocks the first can be shorter
                                const end = full.monitor.firstBar
                                    + (s.bars.length - (bars.length - 1 - bars.indexOf(pointed)) * joined) * full.monitor.barSeconds;
                                const start = Math.max(full.monitor.firstBar, end - joined * full.monitor.barSeconds);
                                const single = full.monitor.period === "30d" && joined === 1;
                                return full.timeText(start) + (single ? "" : "–" + full.timeText(full.monitor.period === "30d" ? end - 1 : end))
                                    + "  " + (pointed[0] === 0 ? i18n("NO DATA") : Uptime.percent(pointed[1] / pointed[0] * 100)
                                              + (pointed[2] === null ? "" : "  " + Uptime.responseTime(pointed[2])));
                            }

                            width: rows.width
                            height: content.height
                            mainText: s.name
                            subText: [
                                pointedText,
                                s.target.replace(/^(tcp|ping):\/\//, "") + "  (" + s.kind + ")",
                                full.monitor.stateText(s),
                                s.checked ? i18n("Last checked: %1", Qt.formatDateTime(new Date(s.checked * 1000), Qt.locale().dateTimeFormat(Locale.ShortFormat))) : "",
                                s.since && s.up !== null ? (s.up ? i18n("Up since: %1", Qt.formatDateTime(new Date(s.since * 1000), Qt.locale().dateTimeFormat(Locale.ShortFormat)))
                                                                : i18n("Down since: %1", Qt.formatDateTime(new Date(s.since * 1000), Qt.locale().dateTimeFormat(Locale.ShortFormat)))) : ""
                            ].filter(t => t).join("\n")
                            textFormat: Text.PlainText

                            Column {
                                id: content
                                width: parent.width
                                spacing: full.lineSpace

                                RowLayout {
                                    width: parent.width
                                    height: full.nameHeight
                                    spacing: full.u * 0.5

                                    Rectangle {
                                        Layout.preferredWidth: Math.round(full.u * 0.55)
                                        Layout.preferredHeight: Math.round(full.u * 0.55)
                                        color: row.tone
                                        opacity: row.s.up === false && !full.host.blink ? 0.3 : 1
                                    }
                                    Label {
                                        Layout.fillWidth: true
                                        text: row.s.name.toUpperCase()
                                        elide: Text.ElideRight
                                        font.underline: nameHover.hovered && row.web
                                        color: row.s.up === false ? full.host.critical : full.host.primary
                                        Accessible.role: row.web ? Accessible.Link : Accessible.StaticText
                                        Accessible.onPressAction: if (row.web) Qt.openUrlExternally(row.s.target)
                                        HoverHandler {
                                            id: nameHover
                                            enabled: row.web
                                            cursorShape: Qt.PointingHandCursor
                                        }
                                        TapHandler {
                                            enabled: row.web
                                            onTapped: Qt.openUrlExternally(row.s.target)
                                        }
                                    }
                                    Label {
                                        visible: full.timeShown || row.s.up === false
                                        text: row.s.up === undefined ? "…" : row.s.up === null ? "?" : row.s.up ? Uptime.responseTime(row.s.ms) : i18nc("a service", "DOWN")
                                        font.bold: row.s.up === false
                                        color: row.s.up === false ? full.host.critical : full.host.withAlpha(full.host.primary, 0.7)
                                    }
                                    Label {
                                        Layout.preferredWidth: Math.ceil(5.3 * full.charF * full.textSize)
                                        horizontalAlignment: Text.AlignRight
                                        text: Uptime.percent(row.s.uptime)
                                        font.bold: true
                                    }
                                }

                                Item {
                                    visible: full.barsShown
                                    width: parent.width
                                    height: full.barHeight
                                    HoverHandler { id: barHover }
                                    Repeater {
                                        model: row.bars.length
                                        Rectangle {
                                            required property int index
                                            readonly property var bar: row.bars[index] ?? [0, 0, null]
                                            readonly property real space: Math.max(1, Math.round(row.width / row.bars.length * 0.25))
                                            readonly property real step: (row.width + space) / Math.max(1, row.bars.length)
                                            // Whole pixels, so that all gaps look the same
                                            x: Math.round(index * step)
                                            width: Math.max(1, Math.round((index + 1) * step) - space - x)
                                            height: parent.height
                                            color: bar[0] === 0 ? full.host.withAlpha(full.host.primary, 0.15) : full.monitor.upColor
                                            opacity: row.pointed && row.pointed !== bar ? 0.55 : 1
                                            Rectangle {
                                                width: parent.width
                                                height: Math.round(parent.height * full.downShare(parent.bar))
                                                color: full.host.critical
                                            }
                                        }
                                    }
                                }

                                RowLayout {
                                    visible: full.detailsShown
                                    width: parent.width
                                    height: full.detailHeight
                                    spacing: full.u * 0.5
                                    Label {
                                        Layout.fillWidth: true
                                        font.pixelSize: full.smallSize
                                        elide: Text.ElideRight
                                        text: {
                                            if (row.pointedText)
                                                return row.pointedText;
                                            if (row.s.up === undefined)
                                                return i18n("CHECKING…");
                                            if (row.s.up === null)
                                                return full.host.say(row.s.error);
                                            const time = row.s.since ? " " + Uptime.duration(full.monitor.now - row.s.since) : "";
                                            return row.s.up ? i18nc("a service", "UP") + time
                                                            : i18nc("a service", "DOWN") + time + " // " + full.host.say(row.s.error);
                                        }
                                        color: row.s.up === false && !row.pointed ? full.host.critical
                                                                                  : full.host.withAlpha(full.host.primary, 0.7)
                                    }
                                    Label {
                                        visible: !!row.s.checked && !row.pointed
                                        font.pixelSize: full.smallSize
                                        text: row.s.kind + " " + full.monitor.ago(row.s.checked ?? 0)
                                        color: full.host.withAlpha(full.host.primary, 0.5)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
