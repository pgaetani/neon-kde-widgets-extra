// SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Based on neon-kde-widgets by sndpkiran, changed since December 2026.

.pragma library

// Saved metric order (comma-separated keys) merged with the default one.
// Metrics missing from a saved order go after their default neighbor.
function merge(savedText, defaultOrder) {
    const o = [...new Set(String(savedText || "").split(",").filter(k => defaultOrder.includes(k)))];
    defaultOrder.forEach((k, i) => {
        if (!o.includes(k))
            o.splice(i > 0 ? o.indexOf(defaultOrder[i - 1]) + 1 : 0, 0, k);
    });
    return o;
}
