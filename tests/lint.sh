#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
# SPDX-License-Identifier: GPL-3.0-or-later

# Check the scripts, workflows and licences. Needs only uv, which downloads the linters
# at the versions given here (https://docs.astral.sh/uv/).
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."

failed=0
check() {
    echo "== $1"
    shift
    "$@" || failed=1
}
check "Shell scripts" uvx --from shellcheck-py==0.12.0.1 shellcheck -x ./*.sh tests/*.sh .github/*.sh
check "Workflows" uvx --from actionlint-py==1.7.12.25 --with shellcheck-py==0.12.0.1 actionlint
check "Workflow security" uvx zizmor@1.34.0 --offline --quiet --min-severity medium .github
check "Python" uvx ruff@0.17.8 check .
check "Licences" uvx reuse@6.3.0 lint --quiet
exit "$failed"
