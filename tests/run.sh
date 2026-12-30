#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
# SPDX-License-Identifier: GPL-3.0-or-later

# Run all tests. Needs Python 3, Qt 6 (qmltestrunner) and Plasma 6's QML modules.
#   tests/run.sh             everything
#   tests/run.sh python      only the Python tests
#   tests/run.sh qml [NAME]  only the QML tests, or one: tests/qml/tst_NAME.qml
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
. tests/qt6.sh

only=${1:-all}
name=${2:-}
failed=0

if [ "$only" = all ] || [ "$only" = python ]; then
    echo "== Python"
    PYTHONDONTWRITEBYTECODE=1 python3 -W error::SyntaxWarning -m unittest discover -s tests/python -t tests/python || failed=1
fi

if [ "$only" = all ] || [ "$only" = qml ]; then
    echo "== QML"
    ./install.sh --build all >/dev/null
    work=$(mktemp -d)
    python3 tests/fake_pihole.py > "$work/port" &
    server=$!
    trap 'kill "$server" 2>/dev/null; rm -rf "$work"' EXIT
    for _ in $(seq 50); do [ -s "$work/port" ] && break; sleep 0.1; done

    # Tells the tests where the fake Pi-hole is: import NeonTest
    mkdir "$work/NeonTest"
    echo "module NeonTest
singleton Env 1.0 Env.qml" > "$work/NeonTest/qmldir"
    echo "pragma Singleton
import QtQml
QtObject { readonly property string pihole: \"http://127.0.0.1:$(cat "$work/port")\" }" > "$work/NeonTest/Env.qml"

    # Stands in for cava: as many bars as the settings say, half of full
    mkdir "$work/bin"
    cat > "$work/bin/cava" <<'EOF'
#!/bin/sh
bars=$(sed -n 's/^bars=//p' "$2")
line=$(printf '500;%.0s' $(seq "$bars"))
while echo "$line"; do sleep 0.05; done
EOF
    chmod +x "$work/bin/cava"

    input=tests/qml
    [ -z "$name" ] || input=tests/qml/tst_$name.qml
    # Fixed locale and time zone, so that the results don't depend on the system
    # and a proxy and a D-Bus that don't exist, so that nothing reaches the internet, or
    # KWallet and the rest of your desktop
    PATH=$work/bin:$PATH http_proxy=${NEON_TEST_PROXY:=http://127.0.0.1:9} https_proxy=$NEON_TEST_PROXY no_proxy=127.0.0.1 \
        DBUS_SESSION_BUS_ADDRESS=unix:path=/nonexistent \
        QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software LC_ALL=C.UTF-8 TZ=UTC QML_DISABLE_DISK_CACHE=1 \
        "$(qt6_tool qmltestrunner)" -input "$input" -import "$work" > "$work/log" 2>&1 || failed=1
    grep -vE '^(PASS |\*{9}|Config:)' "$work/log" || true
    # Errors in QML code are only warnings to the test runner
    if grep -qE '^QWARN.*(TypeError|ReferenceError|Unable to assign|Binding loop)' "$work/log"; then
        echo "The widgets' code gave errors, see above."
        failed=1
    fi
fi

if [ "$failed" -ne 0 ]; then
    echo "There are failures."
    exit 1
fi
echo "All tests passed."
