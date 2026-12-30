// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

// Checks the services with code/check.py, which also keeps their history. It's a separate
// process, so Plasma never waits for a server. `timeout` ends it if it ever hangs.
Item {
    id: source

    property var targets: []             // see parseAddress in uptime.js
    property string period: "24h"
    property int patience: 5             // seconds to wait for an answer
    property bool anyCertificate: false
    property int interval: 60000         // ms

    // Results of the last run; services is target -> result, as described in check.py
    property var services: ({})
    property double firstBar: 0          // start of the graphs (Unix time)
    property int barSeconds: 1800
    property bool historyWorks: true
    property string problem: ""          // why the last run had no results, "" = fine

    readonly property string script: decodeURIComponent(String(Qt.resolvedUrl("../code/check.py")).replace(/^file:\/\//, ""))

    visible: false

    function refresh() { checker.run(); }

    function receive(stdout, exitCode) {
        let reply = null;
        try { reply = JSON.parse(stdout); } catch (e) { /* the process failed */ }
        if (!reply) {
            problem = exitCode === 124 || exitCode === 137 ? "TIMEOUT" : exitCode === 127 ? "PYTHON_3_MISSING" : "CHECK_FAILED";
            return;
        }
        const next = {};
        for (const service of reply.services)
            next[service.target] = service;
        firstBar = reply.firstBar;
        barSeconds = reply.barSeconds;
        historyWorks = !reply.historyError;
        services = next;
        problem = "";
    }

    CommandSource {
        id: checker
        interval: source.interval
        active: source.targets.length > 0
        // Reruns by itself when the command changes
        command: ["timeout", "-k", "2", source.patience * 2 + 15, "python3", "-I", source.script,
                  "--period", source.period, "--timeout", source.patience]
                    .concat(source.anyCertificate ? ["--any-certificate"] : [], ["--"], source.targets).map(quote).join(" ")
        onFinished: (stdout, exitCode) => source.receive(stdout, exitCode)
    }
}
