# =============================================================================
# remove-helm-repository.ps1 - Remove a chart repository from this computer.
#
# Category  : 16-helm (Helm)
# Operation : local (no cluster change)
# Help      : .\remove-helm-repository.ps1 --help   (or remove-helm-repository.bat /?)
#
# Generated from registry/16-helm.yaml by tools/generate.py.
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
  remove-helm-repository  (version 1.0.0, category 16-helm)

PURPOSE
  Remove a chart repository from this computer.

SIMPLE EXPLANATION
  Helm is like a store setup package: one box that contains the shelves, the
  signs and the instructions, installed in one go. This script takes a tag
  or setting off the Helm releases.

WHEN TO USE
  - A label or mark is no longer wanted.

USAGE
  Linux/macOS   ./remove-helm-repository.sh --name VALUE [OPTIONS]
  Windows       remove-helm-repository.bat --name VALUE [OPTIONS]
  PowerShell    .\remove-helm-repository.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Local name of the repository

OPTIONAL ARGUMENTS
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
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
    ./remove-helm-repository.sh --name demo-repo --yes
    ./remove-helm-repository.sh --name demo-repo --dry-run
  Windows
    remove-helm-repository.bat --name demo-repo --yes
    remove-helm-repository.bat --name demo-repo --dry-run

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  helm repo remove <name>

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Releases that were installed from the repository keep running. Only the
  local catalog entry is removed.

REQUIRED DEPENDENCIES
  helm

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm not found on PATH.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-helm-errors and get-helm-release-history for failed releases.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  list-helm-repositories, add-helm-repository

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
'@
Initialize-Tk @{ Name = 'remove-helm-repository'; Purpose = 'Remove a chart repository from this computer.'; Deps = 'helm' } $TkHelp
Add-TkArg 'name' 'value' '' 'name' 1 'Local name of the repository'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkConfirm @("Remove chart repository '$($Opt['name'])' from this computer?")
    if ($Opt['dry-run']) {
        Invoke-TkNote @("DRY RUN: would run: helm repo remove $($Opt['name'])")
    } else {
        Invoke-TkRunCmd @('helm', 'repo', 'remove', "$($Opt['name'])")
    }
}

Start-Tk { Invoke-Main }
