#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-script-help.sh - Show the help of any script without knowing its folder.
#
# Category  : 42-testing (Testing and Script Catalog)
# Operation : local (no cluster change)
# Help      : ./get-script-help.sh --help
#
# Generated from registry/42-testing.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-script-help'
TK_PURPOSE='Show the help of any script without knowing its folder.'
TK_DEPS=''
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-script-help  (version 1.0.0, category 42-testing)

PURPOSE
  Show the help of any script without knowing its folder.

SIMPLE EXPLANATION
  Tests are like the opening checklist: try every till and every door before
  customers arrive. This script reads the current tests and shows them, so
  you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current tests.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-script-help.sh --name VALUE [OPTIONS]
  Windows       get-script-help.bat --name VALUE [OPTIONS]
  PowerShell    .\get-script-help.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Script name without extension, for example get-pods

OPTIONAL ARGUMENTS
  --examples            Show only the examples
  --explain             Show only the explanation
  --output VALUE        Output format: text (default: profile value, else
                        text)
  --output-file VALUE   Save the result to this file
  --help, -h, /?        Show this help and exit
  --version             Show the script version and exit
  --examples            Show usage examples and exit
  --explain             Explain what the script does and exit
  --profile VALUE       Configuration profile (kind, aks, generic, ...)
  --verbose             Show additional details
  --debug               Show diagnostic information (commands that run)
  --no-color            Disable terminal colors
  --non-interactive     Never prompt; fail instead of asking

EXAMPLES
  Linux/macOS
    ./get-script-help.sh --name get-pods
    ./get-script-help.sh --name install-keycloak --examples
    ./get-script-help.sh --name configure-java-mtls --explain
  Windows
    get-script-help.bat --name get-pods
    get-script-help.bat --name install-keycloak --examples
    get-script-help.bat --name configure-java-mtls --explain

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Every script also answers --help, -h and /? itself. Help never needs a
  cluster, credentials or installed tools.
  Unknown name: find it with search-scripts.

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.

RELATED SCRIPTS
  list-scripts, search-scripts

EXIT CODES
  0   Success
  1   General error
  2   Invalid arguments
  3   Missing prerequisite
  4   Cluster unavailable
  5   Permission denied
  6   Resource missing
  7   Timeout
  8   Validation failure
  9   Deployment failure
  10  Authentication failure
  11  Network failure
  12  TLS or certificate failure
  13  Helm failure
  14  Configuration failure
  15  Health check failure
  16  Unsupported operation
  17  Resource conflict
  18  User cancellation
  19  Partial success
  20  Warning promoted to failure
  130 Interrupted with Ctrl+C

DOCUMENTATION
  docs/37-Testing-Guide.md
  https://www.shellcheck.net/wiki/Home
  https://bats-core.readthedocs.io/en/stable/
  https://pester.dev/docs/quick-start
  https://helm.sh/docs/helm/helm_lint/
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value '' 'name' 1 'Script name without extension, for example get-pods'
tk_arg examples flag '' '' 0 'Show only the examples'
tk_arg explain flag '' '' 0 'Show only the explanation'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  if [ -n "${OPT_EXAMPLES}" ]; then
    tk_script_help "${OPT_NAME}" --examples
  elif [ -n "${OPT_EXPLAIN}" ]; then
    tk_script_help "${OPT_NAME}" --explain
  else
    tk_script_help "${OPT_NAME}" --help
  fi
}

tk_run main
