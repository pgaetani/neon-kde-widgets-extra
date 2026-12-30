#!/usr/bin/env bash
# Run a widget in its own window, without installing it or restarting Plasma.
# Usage: ./preview.sh <name>

set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

name=${1:-}
name=${name%/}
name=${name#neon-}
[ -n "$name" ] || { echo "Usage: ./preview.sh <name>" >&2; exit 1; }

./install.sh --build "$name"
exec plasmawindowed "$PWD/build/neon-$name"
