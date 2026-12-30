// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

.pragma library

// Every metric this widget can show, in default order. See template/ for the fields.
// Marks a text for translation; it's translated where it's shown
function N_(text) { return text; }

var list = [
    { key: "status",  name: N_("Blocking status"),      label: "DNS.STATUS",  short: "HOLE",  chars: 4, kind: "switch", panel: true },
    { key: "rate",    name: N_("Query rate"),           label: "DNS.RATE",    short: "RATE",  chars: 7 },
    { key: "blocked", name: N_("Blocked queries"),      label: "DNS.BLOCKED", short: "BLOCK", chars: 5, panel: true },
    { key: "cached",  name: N_("Answered from cache"),  label: "DNS.CACHED",  short: "CACHE", chars: 5 },
    { key: "history", name: N_("24-hour graph"),        label: "DNS.HISTORY", short: "HIST",  kind: "chart" },
    { key: "clients", name: N_("Active clients"),       label: "DNS.CLIENTS", short: "CLNT",  chars: 4 },
    { key: "gravity", name: N_("Domains on blocklist"), label: "DNS.GRAVITY", short: "GRAV",  chars: 6, kind: "number" }
];
