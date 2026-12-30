#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 sndpkiran <https://github.com/sndpkiran/neon-kde-widgets>
# SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Based on neon-kde-widgets by sndpkiran, changed since December 2026.

# Build, install, update or remove these widgets for the current user.
# Adapted from https://github.com/sndpkiran/neon-kde-widgets
# Run ./install.sh --help for usage.

set -euo pipefail

cd "$(dirname "$(readlink -f "$0")")"

# First value of a "Key" in a widget's metadata.json
meta() {
    sed -n "s/.*\"$2\"[[:space:]]*:[[:space:]]*\"\([^\"]*\)\".*/\1/p" "neon-$1/metadata.json" | head -n1
}

# Every neon-*/ folder is a widget
WIDGETS=()
declare -A DESC=()
for f in neon-*/metadata.json; do
    [ -e "$f" ] || continue
    w=${f%/metadata.json} w=${w#neon-}
    WIDGETS+=("$w")
    DESC[$w]="$(meta "$w" Name): $(meta "$w" Description)"
done

if [ -t 1 ]; then
    B=$'\e[1m' DIM=$'\e[2m' C=$'\e[36m' G=$'\e[32m' Y=$'\e[33m' RD=$'\e[31m' R=$'\e[0m'
else
    B="" DIM="" C="" G="" Y="" RD="" R=""
fi

usage() {
    cat <<EOF
${B}Neon KDE Widgets Extra installer${R}

Usage: ./install.sh [options] [widget...]

Widgets: ${WIDGETS[*]} (or "all")
With no widget names, you'll be asked which ones to use.

Options:
  -r, --remove     Uninstall the given widgets instead of installing them
  -b, --build      Only assemble the widgets into build/, don't install
  -p, --package    Make .plasmoid files in dist/, to share or install elsewhere
  -l, --list       Show the widgets and whether they're installed
  -s, --restart    Restart the Plasma desktop afterwards without asking
  -h, --help       Show this help

Examples:
  ./install.sh                 Pick from a menu
  ./install.sh all             Install or update all widgets
  ./install.sh foo bar         Install or update only neon-foo and neon-bar
  ./install.sh -r foo          Uninstall neon-foo

Widgets are installed for your user only. Installing a widget that's
already installed updates it.
EOF
}

die() { printf '%sError:%s %s\n' "$RD" "$R" "$1" >&2; exit 1; }

plugin_id() { meta "$1" Id; }

# Assemble a complete package in build/: the shared files plus the widget's own.
# A widget file with the same name as a shared one replaces it.
build() {
    local out="build/neon-$1"
    rm -rf "$out"
    mkdir -p "$out/contents/ui"
    cp -R shared/ui/. "$out/contents/ui/"
    cp -R "neon-$1/." "$out/"
    cp LICENSE CREDITS.md "$out/"
    rm -f "$out/README.md"  # its pictures and links only work in the repository
    # Only for widgets with a fixed list of metrics
    [ -e "$out/contents/ui/metrics.js" ] || rm "$out/contents/ui/configOrder.qml"
    find "$out" -name __pycache__ -prune -exec rm -r {} +
    translate "$out" "$(plugin_id "$1")"
}

# Compile the translations into the package in $1, under the name Plasma expects for the ID
# in $2. Without gettext the widgets are in English.
translate() {
    local po folder
    if ! command -v msgfmt >/dev/null 2>&1; then
        [ -n "${warned:-}" ] || echo "gettext is not installed, so the widgets will be in English." >&2
        warned=1
        return
    fi
    for po in po/*.po; do
        [ -e "$po" ] || continue
        folder="$1/contents/locale/$(basename "$po" .po)/LC_MESSAGES"
        mkdir -p "$folder"
        msgfmt -o "$folder/plasma_applet_$2.mo" "$po"
    done
}

# Pack build/neon-<name> as dist/neon-<name>-<version>.plasmoid, a zip file. The same
# contents always give the same file, so that anyone can check a release's checksums.
package() {
    local out
    out="dist/neon-$1-$(meta "$1" Version).plasmoid"
    mkdir -p dist
    python3 -I - "build/neon-$1" "$out" <<'EOF'
import sys, zipfile
from pathlib import Path

root, out = Path(sys.argv[1]), sys.argv[2]
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as package:
    for file in sorted(f for f in root.rglob("*") if f.is_file()):
        info = zipfile.ZipInfo(file.relative_to(root).as_posix(), (1980, 1, 1, 0, 0, 0))
        info.external_attr = 0o100644 << 16
        info.compress_type = zipfile.ZIP_DEFLATED
        package.writestr(info, file.read_bytes())
EOF
    echo "  $out"
}

is_installed() {
    # Not grep -q: it stops reading at once, and the broken pipe would count as "no"
    kpackagetool6 -t Plasma/Applet -l 2>/dev/null | grep -xF "$1" >/dev/null
}

list() {
    for w in "${WIDGETS[@]}"; do
        if is_installed "$(plugin_id "$w")"; then state="${G}installed${R}"; else state="${DIM}not installed${R}"; fi
        printf '  %-14s %s  %s\n' "$w" "$state" "${DESC[$w]}"
    done
}

# ---- parse arguments ----
mode=install restart=ask picked=()
while [ $# -gt 0 ]; do
    case "$1" in
        -r|--remove)  mode=remove ;;
        -b|--build)   mode=build ;;
        -p|--package) mode=package ;;
        -l|--list)    mode=list ;;
        -s|--restart) restart=yes ;;
        -h|--help)    usage; exit 0 ;;
        all)          picked=("${WIDGETS[@]}") ;;
        -*)           die "unknown option '$1'. Run ./install.sh --help" ;;
        *)
            name=${1%/}           # tab completion adds a trailing slash
            name=${name#neon-}
            [ -n "${DESC[$name]+x}" ] || die "unknown widget '$1'. Choose from: ${WIDGETS[*]}, all"
            picked+=("$name") ;;
    esac
    shift
done

[ ${#WIDGETS[@]} -gt 0 ] || die "no widgets yet. Create one with ./new-widget.sh"

[ "$mode" = build ] || [ "$mode" = package ] || command -v kpackagetool6 >/dev/null 2>&1 \
    || die "kpackagetool6 not found. These widgets need KDE Plasma 6."

if [ "$mode" = list ]; then
    list
    exit 0
fi

# ---- no widgets given: ask ----
if [ ${#picked[@]} -eq 0 ]; then
    [ -t 0 ] || die "no widgets given. Run ./install.sh --help"
    case "$mode" in remove) verb="uninstall" ;; build) verb="build" ;; package) verb="package" ;; *) verb="install or update" ;; esac
    printf '%sNeon KDE Widgets Extra%s\n\n' "$B" "$R"
    i=1
    for w in "${WIDGETS[@]}"; do
        if is_installed "$(plugin_id "$w")"; then state=" ${G}(installed)${R}"; else state=""; fi
        printf '  %s%d%s) %s%s\n' "$C" "$i" "$R" "${DESC[$w]}" "$state"
        i=$((i + 1))
    done
    printf '  %sa%s) All of them\n\n' "$C" "$R"
    read -r -p "Which widgets do you want to $verb? (e.g. 1 3, or a): " answer
    # Accept commas as separators; split into words without expanding * or ?
    read -r -a answers <<< "${answer//,/ }"
    for a in "${answers[@]}"; do
        case "$a" in
            a|A|all) picked=("${WIDGETS[@]}") ;;
            [1-9]|[1-9][0-9])
                [ "$a" -le ${#WIDGETS[@]} ] || die "no widget number $a"
                picked+=("${WIDGETS[$((a - 1))]}") ;;
            *) die "didn't understand '$a'" ;;
        esac
    done
    [ ${#picked[@]} -gt 0 ] || { echo "Nothing selected."; exit 0; }
    echo
fi

# Drop duplicates, keep order
declare -A seen=()
todo=()
for w in "${picked[@]}"; do
    [ -n "${seen[$w]+x}" ] || { seen[$w]=1; todo+=("$w"); }
done

if [ "$mode" = build ]; then
    for w in "${todo[@]}"; do build "$w"; echo "  build/neon-$w"; done
    exit 0
fi
if [ "$mode" = package ]; then
    for w in "${todo[@]}"; do build "$w"; package "$w"; done
    exit 0
fi

# ---- do it ----
failed=0 changed=0
for w in "${todo[@]}"; do
    id=$(plugin_id "$w")
    name=${DESC[$w]%%:*}
    if [ "$mode" = remove ]; then
        if ! is_installed "$id"; then
            printf '  %s%s%s is not installed\n' "$DIM" "$name" "$R"
            continue
        fi
        action="Uninstalled" args=(-r "$id")
    else
        build "$w"
        if is_installed "$id"; then
            action="Updated" args=(-u "./build/neon-$w")
        else
            action="Installed" args=(-i "./build/neon-$w")
        fi
    fi
    if out=$(kpackagetool6 -t Plasma/Applet "${args[@]}" 2>&1); then
        printf '  %s✓%s %s %s\n' "$G" "$R" "$action" "$name"
        changed=$((changed + 1))
    else
        printf '  %s✗%s %s failed:\n%s\n' "$RD" "$R" "$name" "$out" >&2
        failed=$((failed + 1))
    fi
done

[ "$changed" -gt 0 ] || exit "$failed"

# ---- restart Plasma so the changes load ----
echo
if [ "$mode" = remove ]; then
    echo "Uninstalled widgets still on your desktop or panel will show an error box;"
    echo "right-click it and choose Remove."
else
    echo "Add widgets by right-clicking the desktop and choosing Add Widgets…"
fi
echo "Plasma needs to restart to load the changes. Your open apps are not affected."

if [ "$restart" = ask ] && [ -t 0 ]; then
    read -r -p "Restart the Plasma desktop now? [y/N] " yn
    case "$yn" in [yY]*) restart=yes ;; esac
fi
if [ "$restart" = yes ]; then
    # Plasma usually runs as a systemd user service. Without systemd (or if the
    # session wasn't started through it), restart the plasmashell process directly.
    if systemctl --user restart plasma-plasmashell 2>/dev/null; then
        printf '%sPlasma restarted.%s\n' "$G" "$R"
    elif command -v kquitapp6 >/dev/null 2>&1 && command -v kstart >/dev/null 2>&1; then
        kquitapp6 plasmashell >/dev/null 2>&1 || true
        if ! kstart plasmashell >/dev/null 2>&1; then
            printf '%sCouldn'\''t restart Plasma.%s Log out and back in to load the changes.\n' "$Y" "$R"
            exit 1
        fi
        printf '%sPlasma restarted.%s\n' "$G" "$R"
    else
        printf '%sCouldn'\''t restart Plasma.%s Log out and back in to load the changes.\n' "$Y" "$R"
        exit 1
    fi
else
    printf 'Restart it later with: %ssystemctl --user restart plasma-plasmashell%s\n' "$Y" "$R"
fi

exit "$failed"
