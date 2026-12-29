# =============================================================================
# display-config.ps1 - Show every effective setting with its value and where the value came from.
#
# Category  : 01-configuration (Configuration Profiles)
# Operation : local (no cluster change)
# Help      : .\display-config.ps1 --help   (or display-config.bat /?)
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
  display-config  (version 1.0.0, category 01-configuration)

PURPOSE
  Show every effective setting with its value and where the value came from.

SIMPLE EXPLANATION
  A configuration profile is like the opening-day checklist for one
  particular store: which doors, which tills, which opening hours. This
  script shows the settings currently in effect.

WHEN TO USE
  - You want to know which settings a script will use.

USAGE
  Linux/macOS   ./display-config.sh [OPTIONS]
  Windows       display-config.bat [OPTIONS]
  PowerShell    .\display-config.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --output VALUE        Output format: table, text, json, yaml, csv,
                        markdown, html (default: profile value, else table)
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
    ./display-config.sh
    ./display-config.sh --output json
    ./display-config.sh --profile aks
    ./display-config.sh --profile kind --output json
  Windows
    display-config.bat
    display-config.bat --output json
    display-config.bat --profile aks
    display-config.bat --profile kind --output json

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
  Values of keys that look like credentials (PASSWORD, SECRET, TOKEN, KEY)
  are shown as ********.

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
  get-config-value, validate-config, list-config-profiles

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
Initialize-Tk @{ Name = 'display-config'; Purpose = 'Show every effective setting with its value and where the value came from.'; Deps = '' } $TkHelp
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html' 0 'Output format: table, text, json, yaml, csv, markdown, html (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkNote @("Profile: $(Get-TkVal 'PROFILE')")
    Invoke-TkTable @('KEY,VALUE,SOURCE', 'fn', 'tk_config_show')
}

Start-Tk { Invoke-Main }
