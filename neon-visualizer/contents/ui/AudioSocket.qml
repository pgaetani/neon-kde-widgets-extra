// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtWebSockets

// The local socket code/stream.py sends its frames to. Loaded by AudioSource, since
// not every system has Qt WebSockets installed.
Item {
    id: root

    property string token                // what stream.py has to send first
    property var server: null            // a new one for every stream.py
    property var peer: null              // its connection, once it has
    readonly property int port: server?.port ?? 0
    readonly property bool waiting: server?.listen ?? false

    signal frame(string message)

    // Wait for a new stream.py
    function expect(secret) {
        disconnectPeer();
        token = secret;
        server = maker.createObject(root);
    }
    // Ends stream.py, and cava with it
    function disconnectPeer() {
        token = "";
        if (peer)
            peer.active = false;
        peer = null;
        server?.destroy();
        server = null;
    }

    Component {
        id: maker
        WebSocketServer {
            id: listener
            // Only ever switched off: it doesn't listen reliably when switched on again
            listen: true
            host: "127.0.0.1"
            // Any program and web page on this computer can connect here, so whoever doesn't
            // know the token is turned away, and nobody can once stream.py is in
            onClientConnected: socket => {
                socket.textMessageReceived.connect(message => {
                    if (socket === root.peer) {
                        root.frame(message);
                    } else if (!root.peer && root.token && message === root.token) {
                        root.peer = socket;
                        listener.listen = false;        // the connection stays
                    } else {
                        socket.active = false;
                    }
                });
            }
        }
    }
}
