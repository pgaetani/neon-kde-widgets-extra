// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

// Stands in for NeonCore, which only works inside a Plasma widget
QtObject {
    property string title: "TST.TITLE"
    property string statusText: "LIVE"
    property string offlineText: ""
    property string spokenText: "Test"
    readonly property string noSignal: "NO SIGNAL // " + offlineText
    property var metricInfo: []
    property var graphed: ({})
    property var metricData: ({})
    property bool uniformRows: false
    readonly property var metricKeys: metricInfo.map(m => m.key)
    readonly property var panelKeys: metricKeys

    property bool holo: false
    property int barStyle: 0
    property int numberStyle: 0
    property bool borderEnabled: true
    property bool headerEnabled: true
    property bool glowEnabled: false
    property real glowStrength: 0.7
    property bool scanlinesEnabled: false
    property bool sweepEnabled: false
    property color primary: "cyan"
    property color accent: "magenta"
    property color warning: "yellow"
    property color critical: "red"
    property real backgroundAlpha: 0.75
    property string fontFamily: "monospace"
    property bool vertical: false
    property bool inPanel: false
    property bool fullShown: true
    property bool blink: false
    property bool expanded: false
    readonly property int historyLength: 60
    readonly property var noSamples: []
    readonly property var emptyMetric: ({ label: "", short: "", value: "", detail: "", details: [""], fraction: NaN,
                                          warn: false, crit: false, graph: null, sub: "", trend: "", trendColor: null,
                                          valueColor: null, digits: "", options: [], chart: null })

    function say(code) { return code; }
    function metricInfoFor(key) { return metricInfo.find(m => m.key === key) || { key: key, label: key, short: key }; }
    function kindOf(key) { return metricInfoFor(key).kind || "bar"; }
    function isChart(key) { return kindOf(key) === "chart"; }
    function hasGraph(key) { return !!graphed[key]; }
    function withAlpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }
    function togglePopup() { expanded = !expanded; }
}
