# =============================================================================
# backup-application.ps1 - Back up everything that belongs to one application - every object that carries its name label.
#
# Category  : 39-backup (Backup)
# Operation : read-only
# Help      : .\backup-application.ps1 --help   (or backup-application.bat /?)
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
  backup-application  (version 1.0.0, category 39-backup)

PURPOSE
  Back up everything that belongs to one application - every object that
  carries its name label.

SIMPLE EXPLANATION
  A backup is like a photocopy of the store's records kept in another
  building. This script saves a copy of the backups to files on this
  computer. It reads from the cluster and does not change it.

WHEN TO USE
  - Before a risky change.
  - On a schedule.

USAGE
  Linux/macOS   ./backup-application.sh --name VALUE [OPTIONS]
  Windows       backup-application.bat --name VALUE [OPTIONS]
  PowerShell    .\backup-application.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Application name (the value of the label
                        app.kubernetes.io/name)

OPTIONAL ARGUMENTS
  --output-dir VALUE    Folder in which the backup folder is created
                        [default: ./backups]
  --include-secrets     Also store the VALUES of Secrets - encrypted with a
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
    ./backup-application.sh --namespace demo --name java-api-server
  Windows
    backup-application.bat --namespace demo --name java-api-server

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
  Objects are chosen by the label app.kubernetes.io/name=NAME, which the
  toolkit's charts put on everything they create. Objects without that label
  (a shared ConfigMap, a routing rule from another chart) are not included:
  dependencies.tsv tells you what else the workload needs.
  Secret values are not saved unless you add --include-secrets; then they
  are encrypted (AES-256, key derived from your passphrase with PBKDF2) and
  the passphrase is needed for a restore.
  Cluster-generated fields (uid, resourceVersion, status, the namespace,
  cluster IP addresses ...) are removed, so the files can be applied
  elsewhere. Objects owned by a controller, such as the HPA that KEDA
  creates, are left out.
  This saves configuration, not data. Database content and files in volumes
  need their own backup (backup-keycloak-database, backup-postgresql,
  backup-persistent-data).
  Needs jq on this computer (Linux, macOS and Windows alike); openssl as
  well for --include-secrets.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  backup-namespace, backup-deployment, backup-helm-release,
  restore-application, validate-backup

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
Initialize-Tk @{ Name = 'backup-application'; Purpose = 'Back up everything that belongs to one application - every object that carries its name label.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Application name (the value of the label app.kubernetes.io/name)'
Add-TkArg 'output-dir' 'value' './backups' 'path' 0 'Folder in which the backup folder is created'
Add-TkArg 'include-secrets' 'flag' '' '' 0 'Also store the VALUES of Secrets - encrypted with a passphrase'
Add-TkArg 'passphrase-file' 'value' '' 'file' 0 'File that holds the passphrase for --include-secrets (default: ask without showing it)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkBackupRun @("$($Opt['output-dir'])/application-$($Opt['name'])-$(Get-TkVal 'NS')-$(Get-TkVal 'STAMP')", "application $($Opt['name'])", 'core,istio,keda,monitoring', "app.kubernetes.io/name=$($Opt['name'])", '', 'auto')
}

Start-Tk { Invoke-Main }
