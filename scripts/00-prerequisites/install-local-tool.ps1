# =============================================================================
# install-local-tool.ps1 - Show the official installation commands for a tool, or run the package manager after you confirm.
#
# Category  : 00-prerequisites (Prerequisites and Environment)
# Operation : local (no cluster change)
# Help      : .\install-local-tool.ps1 --help   (or install-local-tool.bat /?)
#
# Generated from registry/00-prerequisites.yaml by tools/generate.py.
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
  install-local-tool  (version 1.0.0, category 00-prerequisites)

PURPOSE
  Show the official installation commands for a tool, or run the package
  manager after you confirm.

SIMPLE EXPLANATION
  Before a grocery store can open, someone has to bring in the tills. This
  script tells you where to get one missing tool from its official source.
  It only installs something when you add --run and then answer yes -
  software is never installed silently.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-local-tool.sh --tool VALUE [OPTIONS]
  Windows       install-local-tool.bat --tool VALUE [OPTIONS]
  PowerShell    .\install-local-tool.ps1 --tool VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --tool VALUE          Tool name, for example kubectl, helm, kind, az, jq

OPTIONAL ARGUMENTS
  --run                 Run the package manager command (winget, brew or
                        apt) after confirmation
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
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
    ./install-local-tool.sh --tool kubectl
    ./install-local-tool.sh --tool helm --run
    ./install-local-tool.sh --tool jq --run --dry-run
  Windows
    install-local-tool.bat --tool kubectl
    install-local-tool.bat --tool helm --run
    install-local-tool.bat --tool jq --run --dry-run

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
  Without --run this script only prints text.
  With --run it executes exactly one package manager command, shown before
  you confirm. Operating system settings are not touched.

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).

REQUIRED PERMISSIONS
  None in the cluster. With --run: permission to install software on this
  computer.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  get-tool-versions, check-prerequisites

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
'@
Initialize-Tk @{ Name = 'install-local-tool'; Purpose = 'Show the official installation commands for a tool, or run the package manager after you confirm.'; Deps = '' } $TkHelp
Add-TkArg 'tool' 'value' '' 'name' 1 'Tool name, for example kubectl, helm, kind, az, jq'
Add-TkArg 'run' 'flag' '' '' 0 'Run the package manager command (winget, brew or apt) after confirmation'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ($Opt['run']) {
        Invoke-TkInstallTool @("$($Opt['tool'])")
    } else {
        Invoke-TkInstallInstructions @("$($Opt['tool'])")
        Invoke-TkNote @('')
        Invoke-TkNote @('Nothing was installed. Add --run to let this script call the package manager (it asks first).')
    }
}

Start-Tk { Invoke-Main }
