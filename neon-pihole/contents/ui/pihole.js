// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

.pragma library

// Base address of the API for what the user entered: "pi.hole", "https://dns.example:8443/admin"...
function apiOf(address) {
    let a = address.trim().replace(/\/+$/, "").replace(/\/(admin|api)$/, "");
    if (a && !/^https?:\/\//i.test(a))
        a = "http://" + a;
    return a ? a + "/api" : "";
}
