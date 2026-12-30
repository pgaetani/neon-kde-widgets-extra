// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtTest
import QtWebSockets
import "../../neon-visualizer/contents/ui"

Item {
    // The real script and a stand-in for cava, that tests/run.sh puts in the PATH
    Component { id: source; AudioSource { bands: 4; stereo: false } }
    TestCase {
        name: "AudioSource"
        function test_bars() {
            const audio = createTemporaryObject(source, this);
            for (let i = 0; i < 2; i++) {               // also after a change in the settings
                tryVerify(() => audio.values.length === audio.bands, 5000, audio.problem);
                compare(audio.problem, "");
                compare(audio.values[1], 0.5);
                compare(audio.silent, false);
                verify(!audio.socket.waiting);
                audio.bands = 6;
                tryVerify(() => audio.command.includes("--bands=6"));
            }
            audio.socket.disconnectPeer();
            tryVerify(() => audio.command === "");      // the script has ended
            compare(audio.values.length, 0);
        }
    }

    AudioSocket { id: audio }
    SignalSpy { id: frames; target: audio; signalName: "frame" }

    component Client: WebSocket {
        property string says
        onStatusChanged: status => { if (status === WebSocket.Open) sendTextMessage(says); }
    }
    Component { id: client; Client {} }

    TestCase {
        name: "AudioSocket"

        function connect(port, says) {
            return createTemporaryObject(client, this, { url: "ws://127.0.0.1:" + port, says: says, active: true });
        }
        function init() { frames.clear(); }
        function cleanup() { audio.disconnectPeer(); }

        function test_closedUntilNeeded() {
            verify(!audio.waiting);
            audio.expect("one");
            verify(audio.waiting);
            verify(audio.port > 0);
            audio.disconnectPeer();
            verify(!audio.waiting);
        }
        function test_onlyTheScript() {
            audio.expect("one");
            const port = audio.port;
            const stranger = connect(port, "two");
            tryCompare(stranger, "status", WebSocket.Closed);
            verify(audio.waiting);                          // still, for the right one
            const script = connect(port, "one");
            tryVerify(() => audio.peer !== null);
            verify(!audio.waiting);                         // the port is closed...
            script.sendTextMessage("1 2|3 4");              // ...but the connection isn't
            tryCompare(frames, "count", 1);
            compare(frames.signalArguments[0][0], "1 2|3 4");
            const late = connect(port, "one");
            tryCompare(late, "status", WebSocket.Error);
            audio.disconnectPeer();
            tryCompare(script, "status", WebSocket.Closed);
        }
        function test_noEmptyToken() {
            audio.expect("");
            const stranger = connect(audio.port, "");
            tryCompare(stranger, "status", WebSocket.Closed);
            compare(audio.peer, null);
        }
    }
}
