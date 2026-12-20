<!--
SPDX-License-Identifier: AGPL-3.0-or-later
Copyright 2026 tcloud
-->
# template-bash

Starting point for a strictly linted bash project. Create a new repository
with **Use this template**.

## What's enforced

[pre-commit](https://pre-commit.com) runs the gate locally and in CI.
Every tool is an Arch Linux package from the `extra` repository. CI
installs the same packages, so both sides run like for like.

- **required tools present**: fails at once and lists every missing tool.
  The repo never installs anything on your machine.
- **bash -n**: syntax check for every shell file.
- **shellcheck**: `.shellcheckrc` sets `enable=all`, so every optional check
  runs. That includes SC2248 (quote everything) and SC2250 (brace every
  variable).
- **shfmt**: format check. Its options live in `.editorconfig` and match
  Google's `-i 2 -ci -bn`. `simplify` stays off because it strips the
  `[[ ]]` quotes that SC2248 requires.
- **scripts/lint_bash_style.bash**: the checks below, which no other tool
  provides.
- **actionlint**: workflow files, plus shellcheck on `run:` blocks.
- **zizmor** (`--offline`): security audit of the workflow files.
- **yamllint**, **yamlfmt**, **markdownlint-cli2**: YAML and Markdown, at the
  same 80-column limit.

Every shell script in this repo passes the full gate. Use them as style
examples.

### lint_bash_style checks

| Code | Check | Source |
| ---- | ----- | ------ |
| P002 | Shebang is exactly `#!/usr/bin/bash` | Google s1.1 |
| P005 | File begins with `#!` | bashate E005 |
| P006 | Lines are at most 80 characters, comments included | Google s5.2 |
| P020 | No `function` keyword; declare with `name() {` | Google s7.1 |
| P043 | No bare `(( ))` statements | Google s6.9 |
| P050 | Shell files are executable | pre-commit-hooks |
| P101 | No `eval` | Google s6.6 |
| P102 | No `alias`; define a function instead | Google s6.10 |
| P103 | Function names are lowercase_with_underscores | Google s7.1 |
| P104 | File names are lowercase_with_underscores | Google s7.4 |
| P105 | A file with functions ends with `main "${@}"` | Google s7.7 |
| P106 | No top-level code after the first function | Google s7.6 |
| P107 | A comment line sits directly above every function | Google s4.2 |

The checks are line-based, so heredoc bodies and strings can cause false
positives. There is no suppression mechanism; restructure the code instead.
P106 treats unindented lines as top-level code, so it relies on shfmt.

## Google Shell Style Guide

The gate targets [Google's Shell Style Guide](docs/shellguide.md). The
vendored copy is unmodified and licensed under CC-BY-3.0.

| Section | Enforced by |
| ------- | ----------- |
| s1.1 Which shell to use | P002, P005 |
| s2.1 File extensions | Deviation; see below |
| s2.2 SUID/SGID | Git does not track setuid bits |
| s3.1 STDOUT vs STDERR | Not enforced |
| s4.1 File header | Not enforced |
| s4.2 Function comments | P107 checks presence, not content |
| s4.3 Implementation comments | Not enforced |
| s4.4 TODO comments | Not enforced |
| s5.1 Indentation | shfmt |
| s5.2 Line length | P006 |
| s5.3 Pipelines | shfmt `binary_next_line` |
| s5.4 Control flow | shfmt |
| s5.5 Case statement | shfmt `switch_case_indent` |
| s5.6 Variable expansion | SC2250 |
| s5.7 Quoting | SC2248 |
| s6.1 ShellCheck | shellcheck |
| s6.2 Command substitution | SC2006 |
| s6.3 Tests | SC2292 |
| s6.4 Testing strings | SC2236, SC2338 |
| s6.5 Wildcard expansion | SC2035 |
| s6.6 Eval | P101 |
| s6.7 Arrays | SC2086, partially |
| s6.8 Pipes to while | SC2030, SC2031 |
| s6.9 Arithmetic | SC2003, SC2007, SC2219, P043 |
| s6.10 Aliases | P102 |
| s7.1 Function names | P020, P103 |
| s7.2 Variable names | Not enforced |
| s7.3 Constants | Not enforced |
| s7.4 Source filenames | P104 |
| s7.5 Use local variables | SC2155, partially |
| s7.6 Function location | P106 |
| s7.7 main | P105 |
| s8.1 Checking return values | Not enforced |
| s8.2 Builtins vs external commands | Not enforced |

The scripts in this repo follow the unenforced sections by hand.

### Deliberate deviations

- The shebang is `#!/usr/bin/bash`, not Google's `#!/bin/bash`.
- Scripts use the `.bash` extension, not `.sh` or no extension.
- P043 bans bare `(( ))` statements. Google only advises against them.
- P107 covers every function. Google exempts short, obvious functions.
- P020 fixes one declaration style: `name() {` without `function`.

## Deliberately excluded

| Tool | Why not |
| ---- | ------- |
| bashate | shfmt and shellcheck cover most of its checks. `lint_bash_style.bash` covers the rest. |
| shellharden | It enforces minimal braces. Upstream declined a braces-everywhere mode (anordal/shellharden#43). SC2248 and SC2250 cover its role. |
| checkbashisms | It checks POSIX sh portability and skips bash scripts by design. |
| beautysh | A second formatter would fight shfmt. |
| pre-commit-hooks | Arch does not package it. P050 covers its executable-bit check. |
| bash-language-server | It is editor tooling that wraps shellcheck and shfmt. The gate runs both directly. |
| super-linter, MegaLinter, Trunk | Meta-linters. This template ships native, project-local configs instead. |
| bats, shellspec, shunit2 | Test frameworks, not linters. |

## Use

1. Generate a repository from this template.
2. Put the required tools on `PATH`: `bash`, `shellcheck`, `shfmt`,
   `actionlint`, `zizmor`, `yamllint`, `yamlfmt`, `markdownlint-cli2`, and
   `pre-commit`. Install the Arch `extra` packages to match CI. The first
   hook names anything missing.
3. Run `pre-commit install`.

CI (`.github/workflows/ci.yml`) runs the same gate in an Arch Linux
container, pinned by digest. `.github/scripts/ci.bash` upgrades the image
and installs the packages from `extra`. Versions follow the repository,
as on an updated workstation.

## License

AGPL-3.0-or-later
