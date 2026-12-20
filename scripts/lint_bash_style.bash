#!/usr/bin/bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright 2026 tcloud
#
# Shell style checks no other linter provides.
#
# Usage: lint_bash_style.bash FILE...
# Output: file:line:1: CODE message
# Exit: 0 clean, 1 findings, 2 error.
set -euo pipefail

readonly COMMENT_RE='^[[:space:]]*#'
readonly SKIP_LINE_RE='^[[:space:]]*(#|$)'
readonly FUNC_DEF_RE='^[[:space:]]*([^[:space:]#()=$]+)\(\)'
readonly FUNC_NAME_RE='^[a-z_][a-z0-9_]*(::[a-z_][a-z0-9_]*)*$'
readonly FILE_NAME_RE='^[a-z0-9_]+(\.(bash|sh))?$'
readonly TOP_LEVEL_CODE_RE='^[^[:space:]}]'
readonly EVAL_RE='^[^#]*(^|[[:space:];&|({])eval([[:space:]]|$)'
readonly ALIAS_RE='^[^#]*(^|[[:space:];&|({])alias([[:space:]]|$)'
readonly MAIN_CALL="main \"\${@}\""

findings=0

#######################################
# Print one finding and count it.
# Globals:
#   findings
# Arguments:
#   File, line number, code, message.
# Outputs:
#   Writes the finding to stdout.
#######################################
report() {
  local file="${1}" lineno="${2}" code="${3}" message="${4}"
  printf '%s:%s:1: %s %s\n' "${file}" "${lineno}" "${code}" "${message}"
  findings=$((findings + 1))
}

#######################################
# Report every line matching an extended regex.
# Arguments:
#   File, regex, code, message.
# Outputs:
#   Writes findings to stdout, errors to stderr.
# Returns:
#   Exits 2 when grep fails.
#######################################
check_regex() {
  local file="${1}" regex="${2}" code="${3}" message="${4}"
  local matched rc
  rc=0
  # grep: 0 matched, 1 clean, 2 error.
  matched="$(
    grep --extended-regexp --line-number "${regex}" "${file}" \
      | cut --delimiter=: --fields=1
  )" || rc="${?}"
  if [[ "${rc}" -gt 1 ]]; then
    echo "${0##*/}: grep exited ${rc} on ${file}" >&2
    exit 2
  fi
  if [[ -z "${matched}" ]]; then
    return 0
  fi
  local lineno
  while IFS= read -r lineno; do
    report "${file}" "${lineno}" "${code}" "${message}"
  done <<<"${matched}"
}

#######################################
# Check function names, headers, layout, and main.
# Arguments:
#   File to check.
# Outputs:
#   Writes findings to stdout.
#######################################
check_structure() {
  local file="${1}"
  local -a lines
  mapfile -t lines <"${file}"

  local i line lineno name previous
  local seen_function=0 needs_main=0
  local last_code='' last_lineno=1
  for i in "${!lines[@]}"; do
    line="${lines[i]}"
    lineno=$((i + 1))
    if [[ "${line}" =~ ${SKIP_LINE_RE} ]]; then
      continue
    fi
    last_code="${line}"
    last_lineno="${lineno}"

    if [[ "${line}" =~ ${FUNC_DEF_RE} ]]; then
      name="${BASH_REMATCH[1]}"
      seen_function=1
      if [[ "${name}" != 'main' ]]; then
        needs_main=1
      fi
      if [[ ! "${name}" =~ ${FUNC_NAME_RE} ]]; then
        report "${file}" "${lineno}" P103 \
          'function name must be lowercase_with_underscores'
      fi
      previous=''
      if ((i > 0)); then
        previous="${lines[i - 1]}"
      fi
      if [[ ! "${previous}" =~ ${COMMENT_RE} ]]; then
        report "${file}" "${lineno}" P107 'function lacks a header comment'
      fi
    elif ((seen_function)) \
      && [[ "${line}" =~ ${TOP_LEVEL_CODE_RE} ]] \
      && [[ "${line}" != "${MAIN_CALL}" ]]; then
      report "${file}" "${lineno}" P106 \
        'top-level code after the first function'
    fi
  done

  if ((needs_main)) && [[ "${last_code}" != "${MAIN_CALL}" ]]; then
    report "${file}" "${last_lineno}" P105 \
      'file has functions; last code line must call main'
  fi
}

#######################################
# Run every check on one file.
# Arguments:
#   File to check.
# Outputs:
#   Writes findings to stdout.
#######################################
check_file() {
  local file="${1}"

  local first_line
  first_line="$(head --lines=1 -- "${file}")"
  if [[ "${first_line:0:2}" != '#!' ]]; then
    report "${file}" 1 P005 'file does not begin with #!'
  elif [[ "${first_line}" != '#!/usr/bin/bash' ]]; then
    report "${file}" 1 P002 'shebang must be #!/usr/bin/bash'
  fi

  if [[ ! "${file##*/}" =~ ${FILE_NAME_RE} ]]; then
    report "${file}" 1 P104 'file name must be lowercase_with_underscores'
  fi

  check_regex "${file}" '.{81,}' P006 'line longer than 80 characters'
  check_regex "${file}" '^[[:space:]]*function[[:space:]]' P020 \
    "'function' keyword used; declare with name() {"
  check_regex "${file}" '^[[:space:]]*\(\(' P043 \
    'bare (( )) exits 1 on zero; use if or assign'
  check_regex "${file}" "${EVAL_RE}" P101 "'eval' used; restructure without it"
  check_regex "${file}" "${ALIAS_RE}" P102 "'alias' used; define a function"
  check_structure "${file}"

  if [[ ! -x "${file}" ]]; then
    report "${file}" 1 P050 'file is not executable (chmod +x)'
  fi
}

#######################################
# Lint every file argument.
# Globals:
#   findings
# Arguments:
#   Files to lint.
# Outputs:
#   Writes findings to stdout, errors to stderr.
# Returns:
#   0 clean, 1 findings, 2 usage error.
#######################################
main() {
  if [[ "${#}" -eq 0 ]]; then
    echo "usage: ${0##*/} FILE..." >&2
    exit 2
  fi

  local file
  for file in "${@}"; do
    if [[ ! -r "${file}" ]]; then
      echo "${0##*/}: cannot read ${file}" >&2
      exit 2
    fi
    check_file "${file}"
  done

  if [[ "${findings}" -gt 0 ]]; then
    echo "${findings} lint_bash_style finding(s)" >&2
    exit 1
  fi
}

main "${@}"
