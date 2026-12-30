// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

// One ksystemstats sensor. List the available IDs with `kstatsviewer --list`.
//   SensorSource { id: cpu; sensorId: "cpu/all/usage"; interval: root.updateInterval }
// The sensors module is loaded at runtime, so a missing one doesn't break the widget.
Item {
    id: probe

    property string sensorId
    property int interval: 1000          // ms
    property bool active: true

    readonly property var sensor: loader.item
    readonly property real value: {      // NaN = no data
        const v = sensor?.value;
        return typeof v === "number" && isFinite(v) ? v : NaN;
    }
    readonly property string text: String(sensor?.formattedValue ?? "")
    readonly property real maximum: sensor?.maximum > 0 ? sensor.maximum : NaN
    // A sensor ID that doesn't exist stays "loading" forever, so give up after a while
    property bool timedOut: false
    readonly property string problem: !isNaN(value) ? "" : timedOut ? i18n("NO SENSOR") : i18n("SCANNING…")

    visible: false

    Loader {
        id: loader
        source: "SensorBackend.qml"
        onLoaded: {
            const sensor = probe.sensor;
            sensor.sensorId = Qt.binding(() => probe.sensorId);
            sensor.enabled = Qt.binding(() => probe.active);
            sensor.updateRateLimit = Qt.binding(() => probe.interval);
        }
    }

    onSensorIdChanged: { timedOut = false; timeout.restart(); }
    Timer {
        id: timeout
        interval: 5000
        running: probe.active
        onTriggered: probe.timedOut = true
    }
}
