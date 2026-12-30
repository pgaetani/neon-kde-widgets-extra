// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import org.kde.plasma.plasma5support as P5Support

// The live spectrum, from cava by way of code/stream.py.
Item {
    id: audio

    property string device: ""           // "" = whatever is playing
    property bool stereo: true
    property int bands: 48
    property int framerate: 60
    property int smoothing: 77           // %
    property int lowFrequency: 50        // Hz
    property int highFrequency: 10000

    // One per band, 0..1. Mono: low to high. Stereo: left high to low, right low to high.
    property var values: []
    property var peaks: []
    property bool silent: true
    property string problem: ""          // reason for the NO SIGNAL screen, "" = fine

    readonly property string script: decodeURIComponent(String(Qt.resolvedUrl("../code/stream.py")).replace(/^file:\/\//, ""))
    readonly property var socket: loader.item
    property string command: ""          // the one running now

    readonly property string options: ["--source=" + device, "--bands=" + bands, "--fps=" + framerate,
                                       "--smoothing=" + smoothing, "--low=" + lowFrequency,
                                       "--high=" + highFrequency].concat(stereo ? ["--stereo"] : [])
                                       .map(quote).join(" ")

    visible: false

    function quote(text) { return "'" + String(text).replace(/'/g, "'\\''") + "'"; }

    function start() {
        if (!socket)
            return;
        const token = Array.from({ length: 4 }, () => Math.random().toString(36).slice(2)).join("");
        socket.expect(token);
        // Everyone on this computer can see the arguments of a program, but not its environment.
        // Only the shell that starts it has the token among them, for a few milliseconds.
        command = "NEON_TOKEN=" + token + " exec python3 -I " + quote(script) + " --port=" + socket.port + " " + options;
        runner.connectSource(command);
    }

    function ended(exitCode) {
        command = "";
        socket.disconnectPeer();
        values = [];
        peaks = [];
        silent = true;
        problem = exitCode === 3 ? "CAVA_MISSING" : exitCode === 5 ? "DEVICE_NOT_FOUND"
                : exitCode === 127 ? "PYTHON_3_MISSING" : "CAVA_STOPPED";
        retry.restart();
    }

    // Wait for the last of several changes, e.g. while the settings are applied
    onOptionsChanged: settle.restart()
    Component.onCompleted: settle.restart()
    Timer {
        id: settle
        interval: 100
        onTriggered: audio.start()
    }
    // The device may be plugged in, or cava installed, in the meantime
    Timer {
        id: retry
        interval: 10000
        onTriggered: audio.start()
    }

    Loader {
        id: loader
        source: "AudioSocket.qml"
        onStatusChanged: {
            if (status === Loader.Error)
                audio.problem = "QT_WEBSOCKETS_MISSING";
        }
    }
    Connections {
        target: audio.socket
        function onFrame(message) {
            const parts = message.split("|").map(p => p.split(" ").map(v => v / 1000));
            audio.values = parts[0];
            audio.peaks = parts[1] ?? [];
            audio.problem = "";
            if (audio.peaks.some(v => v > 0)) {
                quiet.stop();
                audio.silent = false;
            } else if (!audio.silent) {
                quiet.start();
            }
        }
    }
    Timer {
        id: quiet
        interval: 1500
        onTriggered: audio.silent = true
    }

    P5Support.DataSource {
        id: runner
        engine: "executable"
        onNewData: (sourceName, data) => {
            disconnectSource(sourceName);
            if (sourceName === audio.command)     // else: replaced by a newer one
                audio.ended(data["exit code"] ?? -1);
        }
    }
}
