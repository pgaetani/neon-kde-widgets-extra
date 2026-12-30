#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
# SPDX-License-Identifier: GPL-3.0-or-later

# Run Qt 6's qmllint on every assembled widget. It doesn't know two things that Plasma
# adds while a widget runs, so exactly those warnings are left out:
# - i18n() and its variants
# - the settings on Plasmoid.configuration. tests/python/test_packages.py checks those.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
. tests/qt6.sh

./install.sh --build all >/dev/null
python3 - "$(qt6_tool qmllint)" <<'EOF'
import json
import re
import subprocess
import sys
from pathlib import Path

seen = {}
for ui in sorted(Path("build").glob("neon-*/contents/ui")):
    if not Path(ui.parts[1]).exists():      # a widget that's gone
        continue
    out = subprocess.run([sys.argv[1], "--json", "-", *sorted(ui.glob("*.qml"))], capture_output=True, text=True).stdout
    for file in json.loads(out)["files"]:
        path = Path(file["filename"])
        # The shared files are the same in every widget
        own = Path(ui.parts[1], "contents/ui", path.name)
        source = own if own.exists() else Path("shared/ui", path.name)
        lines = source.read_text().split("\n")
        for w in file["warnings"]:
            line, column = w.get("line", 0), w.get("column", 0)
            code = lines[line - 1][column - 1:] if line else ""
            if w["message"] == "Unqualified access" and re.match(r"i18n[cp]*\(", code):
                continue
            if re.fullmatch(r'Member "\w+" not found on type "KConfigPropertyMap"', w["message"]):
                continue
            seen[source, line, column, w["message"]] = w["type"]

for (source, line, column, message), kind in seen.items():
    print(f"{source}:{line}:{column}: {kind}: {message}")
print(f"{len(seen)} warnings")
sys.exit(1 if seen else 0)
EOF
