#!/usr/bin/bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright 2026 tcloud
#
# Fail when any gate tool is missing.
#
# Usage: check_required_tools.bash
# Exit: 0 all present, 1 tool missing.
set -euo pipefail

# pre-commit is omitted: it runs this.
readonly REQUIRED_TOOLS=(
  bash
  shellcheck
  shfmt
  actionlint
  zizmor
  yamllint
  yamlfmt
  markdownlint-cli2
)

missing=0
for tool in "${REQUIRED_TOOLS[@]}"; do
  if ! hash -- "${tool}"; then
    echo "missing required tool: ${tool}" >&2
    missing=1
  fi
done

if [[ "${missing}" -ne 0 ]]; then
  echo 'install the missing tools; this repo installs nothing' >&2
  exit 1
fi
