#!/usr/bin/bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright 2026 tcloud
#
# Install pinned linters, then run the gate.
#
# Usage: bash .github/scripts/ci.bash
set -euo pipefail

# Keep in step with workstation tools.
readonly SHELLCHECK_VERSION='0.12.0'
readonly SHFMT_VERSION='3.14.1'
readonly ACTIONLINT_VERSION='1.7.12'
readonly ZIZMOR_VERSION='1.26.1'
readonly YAMLFMT_VERSION='0.21.0'
readonly PRE_COMMIT_VERSION='4.6.0'
readonly YAMLLINT_VERSION='1.38.0'
readonly MARKDOWNLINT_CLI2_VERSION='0.24.2'

readonly GH='https://github.com'
readonly BIN_DIR="${HOME}/.local/bin"

#######################################
# Download one URL to a path.
# Arguments:
#   URL, destination path.
#######################################
fetch() {
  local url="${1}" dest="${2}"
  curl --location --max-redirs 5 --max-time 300 --fail --silent --show-error \
    --output "${dest}" "${url}"
}

#######################################
# Install the static linter binaries.
# Globals:
#   GH, BIN_DIR, *_VERSION constants
# Arguments:
#   Scratch directory.
#######################################
install_binaries() {
  local work_dir="${1}" url

  # Tarball nests the binary one level.
  url="${GH}/koalaman/shellcheck/releases/download/v${SHELLCHECK_VERSION}"
  fetch "${url}/shellcheck-v${SHELLCHECK_VERSION}.linux.x86_64.tar.xz" \
    "${work_dir}/shellcheck.tar.xz"
  tar --extract --xz --file "${work_dir}/shellcheck.tar.xz" \
    --directory "${work_dir}"
  cp "${work_dir}/shellcheck-v${SHELLCHECK_VERSION}/shellcheck" \
    "${BIN_DIR}/shellcheck"

  # Upstream publishes the bare binary.
  url="${GH}/mvdan/sh/releases/download/v${SHFMT_VERSION}"
  fetch "${url}/shfmt_v${SHFMT_VERSION}_linux_amd64" "${BIN_DIR}/shfmt"
  chmod +x "${BIN_DIR}/shfmt"

  url="${GH}/rhysd/actionlint/releases/download/v${ACTIONLINT_VERSION}"
  fetch "${url}/actionlint_${ACTIONLINT_VERSION}_linux_amd64.tar.gz" \
    "${work_dir}/actionlint.tar.gz"
  tar --extract --gzip --file "${work_dir}/actionlint.tar.gz" \
    --directory "${BIN_DIR}" actionlint

  url="${GH}/zizmorcore/zizmor/releases/download/v${ZIZMOR_VERSION}"
  fetch "${url}/zizmor-x86_64-unknown-linux-gnu.tar.gz" \
    "${work_dir}/zizmor.tar.gz"
  tar --extract --gzip --file "${work_dir}/zizmor.tar.gz" \
    --directory "${BIN_DIR}" zizmor

  url="${GH}/google/yamlfmt/releases/download/v${YAMLFMT_VERSION}"
  fetch "${url}/yamlfmt_${YAMLFMT_VERSION}_Linux_x86_64.tar.gz" \
    "${work_dir}/yamlfmt.tar.gz"
  tar --extract --gzip --file "${work_dir}/yamlfmt.tar.gz" \
    --directory "${BIN_DIR}" yamlfmt
}

#######################################
# Install the Python and Node linters.
# Globals:
#   *_VERSION constants
# Arguments:
#   Scratch directory.
#######################################
install_packages() {
  local work_dir="${1}"

  # uv installs Python tools; no pip.
  fetch 'https://astral.sh/uv/install.sh' "${work_dir}/uv-install.sh"
  sh "${work_dir}/uv-install.sh"
  uv tool install "pre-commit==${PRE_COMMIT_VERSION}"
  uv tool install "yamllint==${YAMLLINT_VERSION}"

  # The runner ships Node.
  npm install --global "markdownlint-cli2@${MARKDOWNLINT_CLI2_VERSION}"
}

#######################################
# Install every linter, then run all hooks.
# Globals:
#   BIN_DIR, PATH
#######################################
main() {
  mkdir --parents "${BIN_DIR}"
  export PATH="${BIN_DIR}:${PATH}"

  local work_dir
  work_dir="$(mktemp --directory)"
  install_binaries "${work_dir}"
  install_packages "${work_dir}"
  rm --recursive --force "${work_dir}"

  pre-commit run --all-files --show-diff-on-failure
}

main "${@}"
