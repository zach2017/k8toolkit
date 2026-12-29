# =============================================================================
# backup-helm-release.ps1 - Save what is needed to reinstall a Helm release - chart name and version, and the values it was installed with.
#
# Category  : 39-backup (Backup)
# Operation : read-only
# Help      : .\backup-helm-release.ps1 --help   (or backup-helm-release.bat /?)
#
# Generated from registry/39-backup.yaml by tools/generate.py.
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
  backup-helm-release  (version 1.0.0, category 39-backup)

PURPOSE
  Save what is needed to reinstall a Helm release - chart name and version,
  and the values it was installed with.

SIMPLE EXPLANATION
  A backup is like a photocopy of the store's records kept in another
  building. This script saves a copy of the backups to files on this
  computer. It reads from the cluster and does not change it.

WHEN TO USE
  - Before a risky change.
  - On a schedule.

USAGE
  Linux/macOS   ./backup-helm-release.sh --release VALUE [OPTIONS]
  Windows       backup-helm-release.bat --release VALUE [OPTIONS]
  PowerShell    .\backup-helm-release.ps1 --release VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --release VALUE       Helm release name

OPTIONAL ARGUMENTS
  --output-dir VALUE    Folder in which the backup folder is created
                        [default: ./backups]
  --include-secrets     Also store the unmasked values - encrypted with a
                        passphrase
  --passphrase-file VALUE
                        File that holds the passphrase for --include-secrets
                        (default: ask without showing it)
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./backup-helm-release.sh --namespace demo --release java-api-server
    ./backup-helm-release.sh --namespace identity --release keycloak --include-secrets --passphrase-file ./secrets/backup-passphrase.txt
  Windows
    backup-helm-release.bat --namespace demo --release java-api-server
    backup-helm-release.bat --namespace identity --release keycloak --include-secrets --passphrase-file .\secrets/backup-passphrase.txt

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
  Saved: helm/RELEASE/release.json (chart, chart version, application
  version, revision) and the user-supplied values.
  Values whose key looks like a password, token or key are replaced by ***
  in the readable copy. If anything was masked, a restore needs the
  encrypted copy (--include-secrets) or your own values file.
  The toolkit's own charts keep passwords out of values (they reference
  Secrets), so their values are saved complete.
  Helm does not record where a chart came from. A restore asks you for the
  chart (a folder, or REPOSITORY/CHART).
  A backup never overwrites an older one: each run makes a new folder with a
  time stamp.

REQUIRED DEPENDENCIES
  kubectl, helm, jq
  jq is needed by the Bash version only; PowerShell reads JSON natively.

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl, helm, jq not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.

RELATED SCRIPTS
  restore-helm-release, get-helm-release-values, backup-namespace,
  validate-backup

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
  docs/31-Backup-and-Restore.md
  https://kubernetes.io/docs/concepts/cluster-administration/manage-deployment/
  https://kubernetes.io/docs/concepts/storage/volume-snapshots/
  https://helm.sh/docs/helm/helm_get_values/
============================================================
'@
Initialize-Tk @{ Name = 'backup-helm-release'; Purpose = 'Save what is needed to reinstall a Helm release - chart name and version, and the values it was installed with.'; Deps = 'kubectl helm jq' } $TkHelp
Add-TkArg 'release' 'value' '' 'k8sname' 1 'Helm release name'
Add-TkArg 'output-dir' 'value' './backups' 'path' 0 'Folder in which the backup folder is created'
Add-TkArg 'include-secrets' 'flag' '' '' 0 'Also store the unmasked values - encrypted with a passphrase'
Add-TkArg 'passphrase-file' 'value' '' 'file' 0 'File that holds the passphrase for --include-secrets (default: ask without showing it)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkBackupHelm @("$($Opt['output-dir'])/helm-$($Opt['release'])-$(Get-TkVal 'NS')-$(Get-TkVal 'STAMP')", "$($Opt['release'])")
}

Start-Tk { Invoke-Main }
