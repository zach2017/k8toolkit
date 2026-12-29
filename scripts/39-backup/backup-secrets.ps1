# =============================================================================
# backup-secrets.ps1 - Record which Secrets a namespace has (names and key names) - and, only on request, their values in encrypted form.
#
# Category  : 39-backup (Backup)
# Operation : read-only
# Help      : .\backup-secrets.ps1 --help   (or backup-secrets.bat /?)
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
  backup-secrets  (version 1.0.0, category 39-backup)

PURPOSE
  Record which Secrets a namespace has (names and key names) - and, only on
  request, their values in encrypted form.

SIMPLE EXPLANATION
  By default this writes down which keys exist, not the keys themselves -
  like a list of who has a locker, without the combinations.

WHEN TO USE
  - Before a risky change.
  - On a schedule.

USAGE
  Linux/macOS   ./backup-secrets.sh [OPTIONS]
  Windows       backup-secrets.bat [OPTIONS]
  PowerShell    .\backup-secrets.ps1 [OPTIONS]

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
    ./backup-secrets.sh --namespace demo
    ./backup-secrets.sh --namespace demo --include-secrets --passphrase-file ./secrets/backup-passphrase.txt
  Windows
    backup-secrets.bat --namespace demo
    backup-secrets.bat --namespace demo --include-secrets --passphrase-file .\secrets/backup-passphrase.txt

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
  Plain-text secret values never touch the disk: they go from the cluster
  through memory straight into the encrypted file.
  Helm's own release records and service-account tokens are left out: they
  belong to the cluster, not to your application.
  Better than backing Secrets up: keep them in a secret manager (Azure Key
  Vault with External Secrets) and recreate them from there.
  Lose the passphrase and the values are gone. Store it separately from the
  backup.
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
  restore-secrets, backup-namespace, validate-backup, get-secrets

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
Initialize-Tk @{ Name = 'backup-secrets'; Purpose = 'Record which Secrets a namespace has (names and key names) - and, only on request, their values in encrypted form.'; Deps = 'kubectl' } $TkHelp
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
    Invoke-TkBackupRun @("$($Opt['output-dir'])/secrets-$(Get-TkVal 'NS')-$(Get-TkVal 'STAMP')", "secrets of $(Get-TkVal 'NS')", 'none', "$($Opt['selector'])", '', 'auto')
}

Start-Tk { Invoke-Main }
