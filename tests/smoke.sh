#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
# SPDX-License-Identifier: GPL-3.0-or-later

# Install every widget with kpackagetool6 and load it in plasmawindowed, without a
# screen, and fail on errors in its QML code. Everything goes into a temporary folder:
# your own widgets and settings aren't touched.
#   tests/smoke.sh             every widget
#   tests/smoke.sh NAME...     only these
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."

if [ "${NEON_SMOKE:-}" != inside ]; then
    # Without a network, which the widgets have to cope with: in a namespace of its own, or
    # where that isn't allowed, with a proxy that doesn't exist. The process namespace also
    # stops the services that D-Bus starts once the test is over.
    apart=()
    if unshare -rnpf --mount-proc true 2>/dev/null; then apart=(unshare -rnpf --mount-proc --kill-child); fi
    home=$(mktemp -d)
    trap 'rm -rf "$home"' EXIT
    mkdir -m 700 "$home/run"
    env -i PATH="$PATH" LC_ALL=C.UTF-8 NEON_SMOKE=inside HOME="$home" XDG_RUNTIME_DIR="$home/run" \
        http_proxy=http://127.0.0.1:9 https_proxy=http://127.0.0.1:9 \
        XDG_DATA_HOME="$home/data" XDG_CONFIG_HOME="$home/config" XDG_STATE_HOME="$home/state" XDG_CACHE_HOME="$home/cache" \
        QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software QML_DISABLE_DISK_CACHE=1 QT_FORCE_STDERR_LOGGING=1 \
        "${apart[@]}" dbus-run-session -- "$0" "$@" 2> "$home/dbus.log" || status=$?
    # 1 is a widget with errors, already shown
    [ "${status:-0}" -le 1 ] || tail -n 20 "$home/dbus.log"
    exit "${status:-0}"
fi

names=("$@")
if [ ${#names[@]} -eq 0 ]; then
    for f in neon-*/metadata.json; do f=${f%/metadata.json}; names+=("${f#neon-}"); done
fi

failed=0
for name in "${names[@]}"; do
    ./install.sh --build "$name" >/dev/null
    kpackagetool6 -t Plasma/Applet -i "build/neon-$name" >/dev/null
    id=$(python3 -c 'import json, sys; print(json.load(open(sys.argv[1]))["KPlugin"]["Id"])' "neon-$name/metadata.json")
    log=$HOME/$name.log
    status=0
    timeout "${NEON_SMOKE_SECONDS:-8}" plasmawindowed "$id" > "$log" 2>&1 || status=$?
    # 124: still running when the time was up, as it should be
    if [ "$status" -ne 124 ] || grep -F "$id" "$log" \
            | grep -E 'Error|is not |unavailable|Cannot|Unable|Binding loop|non-existent' >/dev/null; then
        echo "✗ $name (exit status $status)"
        sed 's/^/    /' "$log"
        failed=1
    else
        echo "✓ $name"
        [ -z "${NEON_SMOKE_VERBOSE:-}" ] || sed 's/^/    /' "$log"
    fi
done
exit "$failed"
