# =============================================================================
# restore-secrets.ps1 - Restore the Secrets of a backup from its encrypted file (asks for the passphrase without showing it).
#
# Category  : 40-restore (Restore)
# Operation : CHANGE (modifies resources)
# Help      : .\restore-secrets.ps1 --help   (or restore-secrets.bat /?)
#
# Generated from registry/40-restore.yaml by tools/generate.py.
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
  restore-secrets  (version 1.0.0, category 40-restore)

PURPOSE
  Restore the Secrets of a backup from its encrypted file (asks for the
  passphrase without showing it).

SIMPLE EXPLANATION
  A backup is like a photocopy of the store's records kept in another
  building. This script puts saved backups back into the cluster. Existing
  ones can be overwritten, so it asks first.

WHEN TO USE
  - Something was lost or broken and you have a backup.

USAGE
  Linux/macOS   ./restore-secrets.sh --backup-dir VALUE [OPTIONS]
  Windows       restore-secrets.bat --backup-dir VALUE [OPTIONS]
  PowerShell    .\restore-secrets.ps1 --backup-dir VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --backup-dir VALUE    Backup folder to restore from

OPTIONAL ARGUMENTS
  --if-exists VALUE     What to do with objects that already exist: fail
                        (stop, change nothing), skip (keep them) or
                        overwrite (replace them) [default: fail]
  --passphrase-file VALUE
                        File that holds the passphrase of the encrypted
                        Secrets (default: ask without showing it)
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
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
    ./restore-secrets.sh --namespace demo --backup-dir ./backups/secrets-demo-20261228T180000Z --dry-run
    ./restore-secrets.sh --namespace demo --backup-dir ./backups/secrets-demo-20261228T180000Z --passphrase-file ./secrets/backup-passphrase.txt --yes
  Windows
    restore-secrets.bat --namespace demo --backup-dir .\backups/secrets-demo-20261228T180000Z --dry-run
    restore-secrets.bat --namespace demo --backup-dir .\backups/secrets-demo-20261228T180000Z --passphrase-file .\secrets/backup-passphrase.txt --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.
  Works only for backups taken with --include-secrets. A backup that holds
  names only cannot give the values back: create those Secrets again.
  The decrypted values exist in memory only and go to the API server over
  its encrypted connection. They are never written to disk or shown.
  With --if-exists skip (or the default fail, after listing them) existing
  Secrets keep their current values; overwrite replaces them.
  A wrong passphrase is detected before anything is changed.
  Needs jq on this computer; openssl as well for --include-secrets.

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  backup-secrets, restore-namespace, get-secrets,
  sync-keycloak-client-secret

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
  https://kubernetes.io/docs/reference/kubectl/generated/kubectl_apply/
  https://kubernetes.io/docs/concepts/storage/volume-snapshots/
============================================================
'@
Initialize-Tk @{ Name = 'restore-secrets'; Purpose = 'Restore the Secrets of a backup from its encrypted file (asks for the passphrase without showing it).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'backup-dir' 'value' '' 'path' 1 'Backup folder to restore from'
Add-TkArg 'if-exists' 'value' 'fail' 'enum:fail,skip,overwrite' 0 'What to do with objects that already exist: fail (stop, change nothing), skip (keep them) or overwrite (replace them)'
Add-TkArg 'passphrase-file' 'value' '' 'file' 0 'File that holds the passphrase of the encrypted Secrets (default: ask without showing it)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['include-secrets'] = 'true'
    Invoke-TkRestoreRun @("$($Opt['backup-dir'])", '^secrets-only$')
}

Start-Tk { Invoke-Main }
