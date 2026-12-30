// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

.pragma library

// Every metric this widget can show, in default order.
//   key    used in main.qml and saved in the order setting: don't rename it later
//   name   shown on the Order settings page
//   label  full rows;  short  dense, tiny and panel views (about 5 characters)
//   kind   "bar" (default), "number" or "switch" (no bar), "chart" (two series over time)
//   chars  widest value text, so the tiny view doesn't shift as values change
//   panel  also show it when the widget is in a panel

// Marks a text for translation; it's translated where it's shown
function N_(text) { return text; }

var list = [
    // EXAMPLE metrics: replace with your own
    { key: "cpu",   name: N_("CPU usage"), label: "CPU.USAGE", short: "CPU",  chars: 4, panel: true },
    { key: "procs", name: N_("Processes"), label: "SYS.PROCS", short: "PROC", chars: 5, panel: true }
];
