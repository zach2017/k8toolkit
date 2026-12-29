#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# add-helm-repository.sh - Add a chart repository to this computer (or refresh its address).
#
# Category  : 16-helm (Helm)
# Operation : local (no cluster change)
# Help      : ./add-helm-repository.sh --help
#
# Generated from registry/16-helm.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='add-helm-repository'
TK_PURPOSE='Add a chart repository to this computer (or refresh its address).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  add-helm-repository  (version 1.0.0, category 16-helm)

PURPOSE
  Add a chart repository to this computer (or refresh its address).

SIMPLE EXPLANATION
  Helm is like a store setup package: one box that contains the shelves, the
  signs and the instructions, installed in one go. This script registers the
  Helm releases on this computer.

WHEN TO USE
  - A new source is needed.

USAGE
  Linux/macOS   ./add-helm-repository.sh --name VALUE --repo-url VALUE [OPTIONS]
  Windows       add-helm-repository.bat --name VALUE --repo-url VALUE [OPTIONS]
  PowerShell    .\add-helm-repository.ps1 --name VALUE --repo-url VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Short local name for the repository
  --repo-url VALUE      Repository address

OPTIONAL ARGUMENTS
  --username VALUE      User name for a private repository
  --password-file VALUE File that holds the password or token (default:
                        hidden prompt)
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
    ./add-helm-repository.sh --name prometheus-community --repo-url https://prometheus-community.github.io/helm-charts
    ./add-helm-repository.sh --name internal --repo-url https://charts.example.com --username deploy --password-file ./secrets/helm-password.txt
  Windows
    add-helm-repository.bat --name prometheus-community --repo-url https://prometheus-community.github.io/helm-charts
    add-helm-repository.bat --name internal --repo-url https://charts.example.com --username deploy --password-file .\secrets/helm-password.txt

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
  The password is given to Helm on standard input, never on the command
  line.
  Only add repositories you trust: a chart can create any resource in your
  cluster.
  The repositories this toolkit uses are listed in config/repositories.yaml;
  the install scripts add them automatically.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.

RELATED SCRIPTS
  list-helm-repositories, update-helm-repositories, remove-helm-repository,
  check-internal-repositories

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
  docs/12-Helm-Command-Reference.md
  https://helm.sh/docs/
  https://helm.sh/docs/topics/charts/
  https://helm.sh/docs/chart_best_practices/
  https://helm.sh/docs/faq/troubleshooting/
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value '' 'name' 1 'Short local name for the repository'
tk_arg repo-url value '' 'url' 1 'Repository address'
tk_arg username value '' 'str' 0 'User name for a private repository'
tk_arg password-file value '' 'file' 0 'File that holds the password or token (default: hidden prompt)'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  tk_helm_repo_add "${OPT_NAME}" "${OPT_REPO_URL}"
  tk_note 'Run update-helm-repositories to download the list of charts.'
}

tk_run main
