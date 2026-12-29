# =============================================================================
# get-config-value.ps1 - Print the effective value of one configuration key.
#
# Category  : 01-configuration (Configuration Profiles)
# Operation : local (no cluster change)
# Help      : .\get-config-value.ps1 --help   (or get-config-value.bat /?)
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
  get-config-value  (version 1.0.0, category 01-configuration)

PURPOSE
  Print the effective value of one configuration key.

SIMPLE EXPLANATION
  A configuration profile is like the opening-day checklist for one
  particular store: which doors, which tills, which opening hours. This
  script reads the current settings and shows them, so you can see what
  exists and how it is doing.

WHEN TO USE
  - You want to see the current settings.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-config-value.sh --key VALUE [OPTIONS]
  Windows       get-config-value.bat --key VALUE [OPTIONS]
  PowerShell    .\get-config-value.ps1 --key VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --key VALUE           Configuration key, for example KEYCLOAK_NAMESPACE

OPTIONAL ARGUMENTS
  --show-secret         Print a credential-like value instead of masking it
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
    ./get-config-value.sh --key KEYCLOAK_NAMESPACE --profile kind
  Windows
    get-config-value.bat --key KEYCLOAK_NAMESPACE --profile kind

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
  display-config, validate-config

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
Initialize-Tk @{ Name = 'get-config-value'; Purpose = 'Print the effective value of one configuration key.'; Deps = '' } $TkHelp
Add-TkArg 'key' 'value' '' 'name' 1 'Configuration key, for example KEYCLOAK_NAMESPACE'
Add-TkArg 'show-secret' 'flag' '' '' 0 'Print a credential-like value instead of masking it'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Write-Output (Invoke-TkConfigGet @($Opt['key']))
}

Start-Tk { Invoke-Main }
