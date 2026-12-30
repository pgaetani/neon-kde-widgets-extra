// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtWebSockets

// The local socket code/stream.py sends its frames to. Loaded by AudioSource, since
// not every system has Qt WebSockets installed.
Item {
    id: root

    property string token                // what stream.py has to send first
    property var peer: null              // its connection, once it has
    readonly property int port: server.port

    signal frame(string message)

    // Ends stream.py, and cava with it
    function disconnectPeer() {
        if (peer)
            peer.active = false;
        peer = null;
    }

    WebSocketServer {
        id: server
        listen: true
        host: "127.0.0.1"
        // Any program and web page on this computer can connect here, so whoever
        // doesn't know the token is turned away
        onClientConnected: socket => {
            socket.textMessageReceived.connect(message => {
                if (socket === root.peer) {
                    root.frame(message);
                } else if (!root.peer && root.token && message === root.token) {
                    root.peer = socket;
                } else {
                    socket.active = false;
                }
            });
        }
    }
}
