#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# cleanup-demo-hosts.sh - Show the hosts-file lines of the demonstration, so that you can remove them yourself (nothing is changed).
#
# Category  : 45-cleanup (Cleanup)
# Operation : read-only
# Help      : ./cleanup-demo-hosts.sh --help
#
# Generated from registry/45-cleanup.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='cleanup-demo-hosts'
TK_PURPOSE='Show the hosts-file lines of the demonstration, so that you can remove them yourself (nothing is changed).'
TK_DEPS=''
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  cleanup-demo-hosts  (version 1.0.0, category 45-cleanup)

PURPOSE
  Show the hosts-file lines of the demonstration, so that you can remove
  them yourself (nothing is changed).

SIMPLE EXPLANATION
  A demonstration is like a guided tour of the store for new employees: the
  same steps, in order, with someone explaining. This script removes only
  what a demonstration created.

WHEN TO USE
  - You are finished with a demonstration.

USAGE
  Linux/macOS   ./cleanup-demo-hosts.sh [OPTIONS]
  Windows       cleanup-demo-hosts.bat [OPTIONS]
  PowerShell    .\cleanup-demo-hosts.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./cleanup-demo-hosts.sh
  Windows
    cleanup-demo-hosts.bat

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  If you imported the demonstration CA into a browser or the operating
  system's trust store, remove it there as well.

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
  configure-demo-hosts, cleanup-demo, cleanup-complete-demo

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
  docs/38-Cleanup-Guide.md
  https://helm.sh/docs/helm/helm_uninstall/
  https://kubernetes.io/docs/concepts/architecture/garbage-collection/
============================================================
TK_HELP_EOF

tk_begin
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  tk_note 'Remove the lines that contain these names from your hosts file (administrator rights needed):'
  tk_say "$(tk_value 'CFG.HOME_HOST') $(tk_value 'CFG.APPLICATION_HOST') $(tk_value 'CFG.API_HOST') $(tk_value 'CFG.ADMIN_HOST') $(tk_value 'CFG.KEYCLOAK_HOST') $(tk_value 'CFG.GRAFANA_HOST') $(tk_value 'CFG.KIALI_HOST')"
  tk_note ''
  tk_note '  Linux and macOS : /etc/hosts'
  tk_note '  Windows         : C:\\Windows\\System32\\drivers\\etc\\hosts   (edit with Notepad started as administrator)'
  tk_note 'They usually sit under the comment line '\''# Kubernetes Platform Toolkit demonstration hosts'\''.'
  tk_note 'This script does not edit the file: the toolkit never changes your operating system.'
}

tk_run main
