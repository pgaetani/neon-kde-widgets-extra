// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

// One ksystemstats sensor. List the available IDs with `kstatsviewer --list`.
//   SensorSource { id: cpu; sensorId: "cpu/all/usage"; interval: root.updateInterval }
// The sensors module is loaded at runtime, so a missing one doesn't break the widget.
Item {
    id: source

    property string sensorId
    property int interval: 1000          // ms
    property bool active: true

    readonly property real value: {      // NaN = no data
        const v = loader.item?.value;
        return typeof v === "number" && isFinite(v) ? v : NaN;
    }
    readonly property string text: String(loader.item?.formattedValue ?? "")
    readonly property real maximum: loader.item?.maximum > 0 ? loader.item.maximum : NaN
    // A sensor ID that doesn't exist stays "loading" forever, so give up after a while
    property bool timedOut: false
    readonly property string problem: !isNaN(value) ? "" : timedOut ? "NO SENSOR" : "SCANNING…"

    visible: false

    Loader {
        id: loader
        source: "SensorBackend.qml"
        onLoaded: {
            item.sensorId = Qt.binding(() => source.sensorId);
            item.enabled = Qt.binding(() => source.active);
            item.updateRateLimit = Qt.binding(() => source.interval);
        }
    }

    onSensorIdChanged: { timedOut = false; timeout.restart(); }
    Timer {
        id: timeout
        interval: 5000
        running: source.active
        onTriggered: source.timedOut = true
    }
}
