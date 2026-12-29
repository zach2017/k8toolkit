# =============================================================================
# backup-namespace.ps1 - Back up the configuration of a whole namespace - workloads, Services, ConfigMaps, RBAC, Istio, KEDA, monitoring and certificate objects.
#
# Category  : 39-backup (Backup)
# Operation : read-only
# Help      : .\backup-namespace.ps1 --help   (or backup-namespace.bat /?)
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
  backup-namespace  (version 1.0.0, category 39-backup)

PURPOSE
  Back up the configuration of a whole namespace - workloads, Services,
  ConfigMaps, RBAC, Istio, KEDA, monitoring and certificate objects.

SIMPLE EXPLANATION
  A manifest backup is a photo of the shop's floor plan and price list -
  enough to set the same shop up again, but it does not contain the goods on
  the shelves (the data).

WHEN TO USE
  - Before a risky change.
  - On a schedule.

USAGE
  Linux/macOS   ./backup-namespace.sh [OPTIONS]
  Windows       backup-namespace.bat [OPTIONS]
  PowerShell    .\backup-namespace.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --output-dir VALUE    Folder in which the backup folder is created
                        [default: ./backups]
  --selector VALUE      Only objects with these labels, for example
                        app.kubernetes.io/name=shop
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
    ./backup-namespace.sh --namespace demo
    ./backup-namespace.sh --namespace demo --include-secrets --passphrase-file ./secrets/backup-passphrase.txt
    ./backup-namespace.sh --namespace demo --selector app.kubernetes.io/part-of=k8s-platform-toolkit --output-dir /mnt/backups
  Windows
    backup-namespace.bat --namespace demo
    backup-namespace.bat --namespace demo --include-secrets --passphrase-file .\secrets/backup-passphrase.txt
    backup-namespace.bat --namespace demo --selector app.kubernetes.io/part-of=k8s-platform-toolkit --output-dir /mnt/backups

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
  A backup never overwrites an older one: each run makes a new folder with a
  time stamp.
  Helm releases are saved as the objects they created. To reinstall with
  Helm instead, also run backup-helm-release for each release.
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

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  validate-backup, restore-namespace, backup-helm-release,
  backup-keycloak-database, backup-persistent-data, verify-restore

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
Initialize-Tk @{ Name = 'backup-namespace'; Purpose = 'Back up the configuration of a whole namespace - workloads, Services, ConfigMaps, RBAC, Istio, KEDA, monitoring and certificate objects.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'output-dir' 'value' './backups' 'path' 0 'Folder in which the backup folder is created'
Add-TkArg 'selector' 'value' '' 'str' 0 'Only objects with these labels, for example app.kubernetes.io/name=shop'
Add-TkArg 'include-secrets' 'flag' '' '' 0 'Also store the VALUES of Secrets - encrypted with a passphrase'
Add-TkArg 'passphrase-file' 'value' '' 'file' 0 'File that holds the passphrase for --include-secrets (default: ask without showing it)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkBackupRun @("$($Opt['output-dir'])/namespace-$(Get-TkVal 'NS')-$(Get-TkVal 'STAMP')", "namespace $(Get-TkVal 'NS')", 'core,istio,keda,monitoring,certs', "$($Opt['selector'])", '', 'auto')
}

Start-Tk { Invoke-Main }
