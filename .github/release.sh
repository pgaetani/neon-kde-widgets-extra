#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
# SPDX-License-Identifier: GPL-3.0-or-later

# Make everything for a release in dist/: the packages, their checksums and the release
# notes, from CHANGELOG.md. Stops if the tag doesn't match the widgets' version.
#   .github/release.sh v0.1.0
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."

version=${1#v}
[[ $1 =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "'$1' isn't a tag like v0.1.0" >&2; exit 1; }
for f in neon-*/metadata.json; do
    grep -qF "\"Version\": \"$version\"" "$f" || { echo "$f has another version than $1" >&2; exit 1; }
done

rm -rf dist
mkdir dist
awk -v head="## [$version]" 'index($0, "## ") == 1 { on = index($0, head) == 1; next } on' CHANGELOG.md > dist/notes.md
grep -q '[^[:space:]]' dist/notes.md || { echo "CHANGELOG.md has nothing about $version" >&2; exit 1; }

./install.sh --package all
(cd dist && sha256sum -- *.plasmoid > SHA256SUMS)
