// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

// Turns its contents so that their bottom edge ends up at another side. They are laid
// out as if nothing happened: `stage` is as wide as that side is long.
// What's on the left stays on the left (or goes to the top), so nothing is upside down.
Item {
    id: turned

    property int side: 0                 // 0 bottom, 1 top, 2 left, 3 right
    readonly property bool sideways: side >= 2
    default property alias content: stage.data

    Item {
        id: stage
        width: turned.sideways ? turned.height : turned.width
        height: turned.sideways ? turned.width : turned.height
        transform: Matrix4x4 {
            matrix: turned.side === 1 ? Qt.matrix4x4(1, 0, 0, 0,   0, -1, 0, turned.height,   0, 0, 1, 0,   0, 0, 0, 1)
                  : turned.side === 2 ? Qt.matrix4x4(0, -1, 0, turned.width,   1, 0, 0, 0,   0, 0, 1, 0,   0, 0, 0, 1)
                  : turned.side === 3 ? Qt.matrix4x4(0, 1, 0, 0,   1, 0, 0, 0,   0, 0, 1, 0,   0, 0, 0, 1)
                  : Qt.matrix4x4()
        }
    }
}
