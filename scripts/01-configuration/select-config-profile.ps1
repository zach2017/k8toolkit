# =============================================================================
# select-config-profile.ps1 - Remember a profile as the default for later commands on this computer.
#
# Category  : 01-configuration (Configuration Profiles)
# Operation : local (no cluster change)
# Help      : .\select-config-profile.ps1 --help   (or select-config-profile.bat /?)
#
# Generated from registry/01-configuration.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib\powershell) and run tools/generate.py again.
# =============================================================================
$ErrorActionPreference = 'Stop'
. ([IO.Path]::Combine($PSScriptRoot, '..', '..', 'lib', 'powershell', 'Tk.ps1'))

$TkHelp = @'
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  select-config-profile  (version 1.0.0, category 01-configuration)

PURPOSE
  Remember a profile as the default for later commands on this computer.

SIMPLE EXPLANATION
  A configuration profile is like the opening-day checklist for one
  particular store: which doors, which tills, which opening hours. This
  script remembers your choice on this computer.

WHEN TO USE
  - You want every later command to use the same profile.

USAGE
  Linux/macOS   ./select-config-profile.sh --name VALUE [OPTIONS]
  Windows       select-config-profile.bat --name VALUE [OPTIONS]
  PowerShell    .\select-config-profile.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Profile to make active (kind, docker-desktop, aks,
                        generic, onprem, airgap)

OPTIONAL ARGUMENTS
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
    ./select-config-profile.sh --name kind
    ./select-config-profile.sh --name aks --dry-run
  Windows
    select-config-profile.bat --name kind
    select-config-profile.bat --name aks --dry-run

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
  This does not change your kubeconfig. The Kubernetes context is only
  changed by switch-context.
  --profile on the command line and the TK_PROFILE variable still win over
  the remembered choice.

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).

REQUIRED PERMISSIONS
  None in the cluster. Writes config/.active-profile.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  list-config-profiles, display-config, switch-context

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
'@
Initialize-Tk @{ Name = 'select-config-profile'; Purpose = 'Remember a profile as the default for later commands on this computer.'; Deps = '' } $TkHelp
Add-TkArg 'name' 'value' '' 'name' 1 'Profile to make active (kind, docker-desktop, aks, generic, onprem, airgap)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkConfigSelect @("$($Opt['name'])")
}

Start-Tk { Invoke-Main }
