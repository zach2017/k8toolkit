# =============================================================================
# backup-kubeconfig.ps1 - Copy your kubeconfig file(s) to a backup folder with owner-only permissions.
#
# Category  : 03-contexts (Kubernetes Contexts)
# Operation : local (no cluster change)
# Help      : .\backup-kubeconfig.ps1 --help   (or backup-kubeconfig.bat /?)
#
# Generated from registry/03-contexts.yaml by tools/generate.py.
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
  backup-kubeconfig  (version 1.0.0, category 03-contexts)

PURPOSE
  Copy your kubeconfig file(s) to a backup folder with owner-only
  permissions.

SIMPLE EXPLANATION
  A kubeconfig is your key ring for clusters. This script makes a spare copy
  of the key ring before you change it. The copy contains the same keys as
  the original, so it is stored with owner-only permissions and must be kept
  private.

WHEN TO USE
  - Before a risky change.
  - On a schedule.

USAGE
  Linux/macOS   ./backup-kubeconfig.sh [OPTIONS]
  Windows       backup-kubeconfig.bat [OPTIONS]
  PowerShell    .\backup-kubeconfig.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --output-dir VALUE    Folder for the copies [default:
                        ./backups/kubeconfig]
  --dry-run             Preview the change without applying it
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./backup-kubeconfig.sh
    ./backup-kubeconfig.sh --dry-run
  Windows
    backup-kubeconfig.bat
    backup-kubeconfig.bat --dry-run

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
  The backup contains credentials. Do not commit it and do not share it. The
  backups folder is ignored by Git.

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).
  Optional: kubectl.

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  check-kubeconfig, switch-context, get-aks-credentials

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
  docs/02-Kubernetes-Basics.md
  https://kubernetes.io/docs/concepts/configuration/organize-cluster-access-kubeconfig/
  https://kubernetes.io/docs/tasks/access-application-cluster/configure-access-multiple-clusters/
============================================================
'@
Initialize-Tk @{ Name = 'backup-kubeconfig'; Purpose = 'Copy your kubeconfig file(s) to a backup folder with owner-only permissions.'; Deps = '' } $TkHelp
Add-TkArg 'output-dir' 'value' './backups/kubeconfig' 'path' 0 'Folder for the copies'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkBackupKubeconfig @("$($Opt['output-dir'])")
}

Start-Tk { Invoke-Main }
