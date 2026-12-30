#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
# SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Based on neon-kde-widgets by sndpkiran, changed since December 2026.

# Run a widget in its own window, without installing it or restarting Plasma.
# Usage: ./preview.sh <name>

set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

name=${1:-}
name=${name%/}
name=${name#neon-}
[ -n "$name" ] || { echo "Usage: ./preview.sh <name>" >&2; exit 1; }

./install.sh --build "$name"
# plasmawindowed looks for translations before it knows the package has some, unlike the desktop
export XDG_DATA_DIRS="$PWD/build/neon-$name/contents:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
exec plasmawindowed "$PWD/build/neon-$name"
