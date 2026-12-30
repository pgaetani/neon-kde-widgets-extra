# SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
# SPDX-License-Identifier: GPL-3.0-or-later

# Sourced by the test scripts.
# shellcheck shell=bash

# Path of a Qt 6 tool. The one in PATH is often still Qt 5's, or missing.
qt6_tool() {
    local dir
    for dir in "$(qtpaths6 --query QT_INSTALL_BINS 2>/dev/null)" /usr/lib/qt6/bin /usr/lib64/qt6/bin; do
        if [ -n "$dir" ] && [ -x "$dir/$1" ]; then
            echo "$dir/$1"
            return
        fi
    done
    echo "Qt 6's $1 not found" >&2
    return 1
}
