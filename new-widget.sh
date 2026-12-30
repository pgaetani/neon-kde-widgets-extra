#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
# SPDX-License-Identifier: GPL-3.0-or-later

# Create a new widget from template/.
# Usage: ./new-widget.sh <name> ["Title"] ["Description"]

set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

# Start of every plugin ID. For widgets of your own, set NEON_ID_PREFIX to a name you own,
# such as io.github.<your account>, before making them: changing a widget's ID later
# means adding it to the desktop again.
ID_PREFIX="${NEON_ID_PREFIX:-io.github.pgaetani}"

die() { echo "Error: $1" >&2; exit 1; }

name=${1:-}
name=${name#neon-}
[[ $name =~ ^[a-z][a-z0-9]*(-[a-z0-9]+)*$ ]] \
    || die "give a lowercase name, e.g. ./new-widget.sh battery \"Neon Battery\" \"Battery health and charge\""
dir="neon-$name"
[ ! -e "$dir" ] || die "$dir already exists"

title=${2:-"Neon ${name^}"}
description=${3:-"Neon HUD-style $name monitor"}
# Shown publicly in the widget's About page. Not read from git or the system,
# so your name only ends up in the files if you choose to put it there.
author="${NEON_AUTHOR:-neon-kde-widgets-extra contributors}"
case "$title$description$author" in *[\"\\]*) die "quotes and backslashes aren't supported in the texts" ;; esac

cp -R template "$dir"
for f in "$dir/metadata.json" "$dir/contents/ui/main.qml"; do
    text=$(<"$f")
    text=${text//@ID@/"$ID_PREFIX.neon${name//-/}"}
    text=${text//@TITLE@/"$title"}
    text=${text//@DESCRIPTION@/"$description"}
    text=${text//@AUTHOR@/"$author"}
    header=${name//-/.}
    text=${text//@HEADER@/"SYS.${header^^}"}
    printf '%s\n' "$text" > "$f"
done

cat <<EOF
Created $dir/

  contents/ui/metrics.js         what it can show
  contents/ui/main.qml           where the data comes from
  contents/ui/configMetrics.qml  its settings page
  contents/config/main.xml       its settings and their defaults

Try it with: ./preview.sh $name
EOF
