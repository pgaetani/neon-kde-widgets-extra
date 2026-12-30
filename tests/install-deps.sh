#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
# SPDX-License-Identifier: GPL-3.0-or-later

# Install what the tests need, in a fresh Arch or Debian container. Used by the CI; on
# your own computer you most likely have all of it, as part of Plasma.
set -euo pipefail

if command -v pacman >/dev/null; then
    pacman -Syu --noconfirm --needed git python gettext ttf-dejavu qt6-declarative qt6-websockets \
        plasma-workspace plasma5support libplasma kpackage kcmutils kirigami libksysguard
elif command -v apt-get >/dev/null; then
    export DEBIAN_FRONTEND=noninteractive
    apt-get update
    apt-get install -y --no-install-recommends git python3 gettext fonts-dejavu-core dbus-daemon \
        qt6-declarative-dev-tools qml-qt6 qml6-module-qttest qml6-module-qtwebsockets \
        qml6-module-qtquick-{controls,effects,layouts,shapes,templates,window} \
        qml6-module-org-kde-{kirigami,kcmutils,kquickcontrols,ksysguard} \
        qml6-module-org-kde-plasma-plasma5support plasma-desktoptheme \
        plasma-workspace kpackagetool6
else
    echo "Only for Arch and Debian containers" >&2
    exit 1
fi
