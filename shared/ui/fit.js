// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

.pragma library

// How to show the details of "number" rows, given for each row the scales at which its
// details fit, longest first (FlatRow.fits): the first version that fits all of the rows
// without getting much smaller, else the shortest one.
var MIN_SCALE = 0.7;

function best(rows) {
    const levels = Math.max(1, ...rows.map(f => f.length));
    for (let level = 0; ; level++) {
        const scale = Math.min(1, ...rows.map(f => f[Math.min(level, f.length - 1)]));
        if (scale >= 0.85 || level >= levels - 1)
            return { level: level, scale: Math.max(MIN_SCALE, scale) };
    }
}
