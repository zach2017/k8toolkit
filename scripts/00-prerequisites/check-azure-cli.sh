#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-azure-cli.sh - Check that Azure CLI is installed and new enough.
#
# Category  : 00-prerequisites (Prerequisites and Environment)
# Operation : local (no cluster change)
# Help      : ./check-azure-cli.sh --help
#
# Generated from registry/00-prerequisites.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-azure-cli'
TK_PURPOSE='Check that Azure CLI is installed and new enough.'
TK_DEPS=''
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-azure-cli  (version 1.0.0, category 00-prerequisites)

PURPOSE
  Check that Azure CLI is installed and new enough.

SIMPLE EXPLANATION
  Before a grocery store can open, the tills and the scales must work. This
  script checks one tool: Azure CLI is used by the AKS scripts. It tells you
  whether the tool is installed, which version you have and which version is
  the minimum.

WHEN TO USE
  - Before using scripts that need Azure CLI.
  - After installing or upgrading Azure CLI.

USAGE
  Linux/macOS   ./check-azure-cli.sh [OPTIONS]
  Windows       check-azure-cli.bat [OPTIONS]
  PowerShell    .\check-azure-cli.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --fail-on-warning     Return exit code 20 when warnings are found
  --output VALUE        Output format: text, json, yaml, csv, markdown, html
                        (default: profile value, else text)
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
    ./check-azure-cli.sh
    ./check-azure-cli.sh --output json
  Windows
    check-azure-cli.bat
    check-azure-cli.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  az account show --query name -o tsv --only-show-errors

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).
  Optional: az, kubectl.

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.

RELATED SCRIPTS
  check-prerequisites, get-tool-versions, install-local-tool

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
  docs/03-Tool-Installation.md
  https://kubernetes.io/docs/tasks/tools/
  https://helm.sh/docs/intro/install/
============================================================
TK_HELP_EOF

tk_begin
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  tk_lreport 'Azure CLI check'
  tk_check 'Azure CLI is installed' ok '' 3 'Azure CLI was not found on PATH. It is used by the AKS scripts.' 'install-local-tool get-tool-versions' fn tk_tool_version az
  if tk_ok has az; then
    tk_show 'Installed version' fn tk_tool_version az
    tk_show Location fn tk_tool_path az
    tk_check 'Version meets the minimum' ok '' 3 'The installed version is older than the minimum this toolkit was written for. Upgrade it.' install-local-tool fn tk_tool_at_least az
    tk_wcheck 'Azure CLI is signed in' ok '' 10 'Not signed in. Run azure-login before the AKS scripts.' 'azure-login check-azure-login' x az account show --query name -o tsv --only-show-errors
  fi
  tk_endreport
}

tk_run main
