#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# initialize-config.sh - Create your own profile files (config/NAME.env) from the examples.
#
# Category  : 01-configuration (Configuration Profiles)
# Operation : local (no cluster change)
# Help      : ./initialize-config.sh --help
#
# Generated from registry/01-configuration.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='initialize-config'
TK_PURPOSE='Create your own profile files (config/NAME.env) from the examples.'
TK_DEPS=''
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  initialize-config  (version 1.0.0, category 01-configuration)

PURPOSE
  Create your own profile files (config/NAME.env) from the examples.

SIMPLE EXPLANATION
  A configuration profile is like the opening-day checklist for one store.
  The toolkit ships example checklists; this script makes your own copies so
  you can fill in your store's details. Your copies are ignored by Git, so
  they are never committed by accident.

WHEN TO USE
  - First use of the toolkit on this computer.

USAGE
  Linux/macOS   ./initialize-config.sh [OPTIONS]
  Windows       initialize-config.bat [OPTIONS]
  PowerShell    .\initialize-config.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Only this profile (default: all)
  --force               Overwrite an existing profile file
  --dry-run             Preview the change without applying it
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
    ./initialize-config.sh
    ./initialize-config.sh --name aks
    ./initialize-config.sh --name kind --force --dry-run
  Windows
    initialize-config.bat
    initialize-config.bat --name aks
    initialize-config.bat --name kind --force --dry-run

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
  Existing files are kept unless --force is given.
  New files get owner-only permissions on Linux and macOS.

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).

REQUIRED PERMISSIONS
  None in the cluster. Writes files in the config folder.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  select-config-profile, validate-config, display-config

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
  docs/04-Configuration-Profiles.md
  https://kubernetes.io/docs/concepts/configuration/organize-cluster-access-kubeconfig/
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value '' 'name' 0 'Only this profile (default: all)'
tk_arg force flag '' '' 0 'Overwrite an existing profile file'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_parse "$@"

main() {
  local _i _k _v
  tk_config_init
}

tk_run main
