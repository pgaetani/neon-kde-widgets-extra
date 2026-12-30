// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

// A repeating timer that follows the clock, so that it runs at the same moments in every
// widget. The desktop is one picture: eight widgets that change something together cost one
// redraw, but eight at different moments cost eight.
Timer {
    id: timer
    property int every: 66               // ms

    // From now until the next beat. Timers can be a little early: that beat has been then.
    function untilNext(now) {
        const wait = every - now % every;
        return wait < every / 3 ? wait + every : wait;
    }

    interval: every
    repeat: true
    onTriggered: interval = untilNext(Date.now())
}
