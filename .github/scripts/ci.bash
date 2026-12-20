#!/usr/bin/bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright 2026 tcloud
#
# Install the gate's Arch packages, then run it.
#
# Usage: bash .github/scripts/ci.bash
set -euo pipefail

# Same packages as the workstation.
readonly PACKAGES=(
  shellcheck
  shfmt
  actionlint
  zizmor
  yamllint
  yamlfmt
  markdownlint-cli2
  pre-commit
)

pacman --sync --refresh --sysupgrade --needed --noconfirm "${PACKAGES[@]}"
pre-commit run --all-files --show-diff-on-failure
