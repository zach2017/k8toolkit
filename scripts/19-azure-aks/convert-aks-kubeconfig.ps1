# =============================================================================
# convert-aks-kubeconfig.ps1 - Convert AKS kubeconfig entries to sign in through kubelogin with your Azure CLI session.
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : CHANGE (modifies resources)
# Help      : .\convert-aks-kubeconfig.ps1 --help   (or convert-aks-kubeconfig.bat /?)
#
# Generated from registry/19-azure-aks.yaml by tools/generate.py.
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
  convert-aks-kubeconfig  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Convert AKS kubeconfig entries to sign in through kubelogin with your
  Azure CLI session.

SIMPLE EXPLANATION
  AKS is like renting a fully managed store building from Microsoft: they
  run the manager's office (control plane), you run the departments. This
  script rewrites a local file into another form.

WHEN TO USE
  - Your kubeconfig must use a different sign-in method.

USAGE
  Linux/macOS   ./convert-aks-kubeconfig.sh [OPTIONS]
  Windows       convert-aks-kubeconfig.bat [OPTIONS]
  PowerShell    .\convert-aks-kubeconfig.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --login-mode VALUE    How kubelogin obtains tokens [default: azurecli]
  --kubeconfig VALUE    Kubeconfig file to convert (default: your own)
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
    ./convert-aks-kubeconfig.sh
    ./convert-aks-kubeconfig.sh --login-mode devicecode
    ./convert-aks-kubeconfig.sh --dry-run
  Windows
    convert-aks-kubeconfig.bat
    convert-aks-kubeconfig.bat --login-mode devicecode
    convert-aks-kubeconfig.bat --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubelogin convert-kubeconfig --login=<login-mode> [--kubeconfig=<kubeconfig>]

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  azurecli reuses the session of azure-login, so no second sign-in is
  needed. Use devicecode on machines without a browser.
  A backup of your kubeconfig is made first.
  Needed for AKS clusters with Microsoft Entra ID integration; clusters with
  local accounts work without kubelogin.

REQUIRED DEPENDENCIES
  kubelogin

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubelogin not found on PATH.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  get-aks-credentials, check-kubelogin, check-aks-azure-rbac,
  check-cluster-access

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
  docs/08-Azure-AKS-Guide.md
  https://learn.microsoft.com/azure/aks/
  https://learn.microsoft.com/cli/azure/aks
  https://learn.microsoft.com/azure/aks/concepts-identity
  https://azure.github.io/kubelogin/
============================================================
'@
Initialize-Tk @{ Name = 'convert-aks-kubeconfig'; Purpose = 'Convert AKS kubeconfig entries to sign in through kubelogin with your Azure CLI session.'; Deps = 'kubelogin' } $TkHelp
Add-TkArg 'login-mode' 'value' 'azurecli' 'enum:azurecli,devicecode,interactive,workloadidentity,msi' 0 'How kubelogin obtains tokens'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Kubeconfig file to convert (default: your own)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkConfirm @("Convert the Azure entries of your kubeconfig to use kubelogin ($($Opt['login-mode']))?")
    if ($Opt['dry-run']) {
        Invoke-TkNote @("DRY RUN: would run: kubelogin convert-kubeconfig -l $($Opt['login-mode'])")
    } else {
        Invoke-TkBackupKubeconfig @("$(Get-TkVal 'ROOT')/backups/kubeconfig")
        $a = @('kubelogin', 'convert-kubeconfig', "--login=$($Opt['login-mode'])")
        if ($Opt['kubeconfig']) { $a += "--kubeconfig=$($Opt['kubeconfig'])" }
        Invoke-TkRunCmd $a
        Invoke-TkNote @("Converted. kubectl now gets tokens through kubelogin ($($Opt['login-mode'])).")
    }
}

Start-Tk { Invoke-Main }
