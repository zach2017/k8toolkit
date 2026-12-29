# =============================================================================
# restore-namespace.ps1 - Restore everything in a backup folder into a namespace, in a safe order, after checking for conflicts.
#
# Category  : 40-restore (Restore)
# Operation : CHANGE (modifies resources)
# Help      : .\restore-namespace.ps1 --help   (or restore-namespace.bat /?)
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
  restore-namespace  (version 1.0.0, category 40-restore)

PURPOSE
  Restore everything in a backup folder into a namespace, in a safe order,
  after checking for conflicts.

SIMPLE EXPLANATION
  Restoring is rebuilding the shop from the floor-plan photo: first the
  walls and the staff list, then the shelves, then the signs. If a shelf
  already stands where the photo shows one, the builder stops and asks
  before touching it.

WHEN TO USE
  - Something was lost or broken and you have a backup.

USAGE
  Linux/macOS   ./restore-namespace.sh --backup-dir VALUE [OPTIONS]
  Windows       restore-namespace.bat --backup-dir VALUE [OPTIONS]
  PowerShell    .\restore-namespace.ps1 --backup-dir VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --backup-dir VALUE    Backup folder to restore from

OPTIONAL ARGUMENTS
  --if-exists VALUE     What to do with objects that already exist: fail
                        (stop, change nothing), skip (keep them) or
                        overwrite (replace them) [default: fail]
  --include-secrets     Also restore the Secrets from the encrypted file in
                        the backup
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
    ./restore-namespace.sh --namespace demo --backup-dir ./backups/namespace-demo-20261228T180000Z --dry-run
    ./restore-namespace.sh --namespace demo-copy --backup-dir ./backups/namespace-demo-20261228T180000Z --yes
    ./restore-namespace.sh --namespace demo --backup-dir ./backups/namespace-demo-20261228T180000Z --if-exists skip --include-secrets --passphrase-file ./secrets/backup-passphrase.txt --yes
  Windows
    restore-namespace.bat --namespace demo --backup-dir .\backups/namespace-demo-20261228T180000Z --dry-run
    restore-namespace.bat --namespace demo-copy --backup-dir .\backups/namespace-demo-20261228T180000Z --yes
    restore-namespace.bat --namespace demo --backup-dir .\backups/namespace-demo-20261228T180000Z --if-exists skip --include-secrets --passphrase-file .\secrets/backup-passphrase.txt --yes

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
  The target namespace must exist (create-namespace) and carry the labels it
  needs, for example for sidecar injection - a restore does not create or
  label namespaces.
  Stops before changing anything when objects already exist (unless
  --if-exists says otherwise), when a checksum does not match, or when the
  cluster lacks a needed CRD.
  Restoring into another namespace: references to the old namespace inside
  objects are listed for review, not rewritten.
  Without --include-secrets the Secrets are not restored; the script lists
  their names so that you can create them again.
  Workloads start as soon as they are applied. If their Secrets or data are
  missing they will fail until you provide them (dependencies.tsv in the
  backup tells you what they need).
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
  validate-backup, verify-restore, backup-namespace, restore-secrets,
  restore-keycloak-database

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
Initialize-Tk @{ Name = 'restore-namespace'; Purpose = 'Restore everything in a backup folder into a namespace, in a safe order, after checking for conflicts.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'backup-dir' 'value' '' 'path' 1 'Backup folder to restore from'
Add-TkArg 'if-exists' 'value' 'fail' 'enum:fail,skip,overwrite' 0 'What to do with objects that already exist: fail (stop, change nothing), skip (keep them) or overwrite (replace them)'
Add-TkArg 'include-secrets' 'flag' '' '' 0 'Also restore the Secrets from the encrypted file in the backup'
Add-TkArg 'passphrase-file' 'value' '' 'file' 0 'File that holds the passphrase of the encrypted Secrets (default: ask without showing it)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkRestoreRun @("$($Opt['backup-dir'])", 'all')
}

Start-Tk { Invoke-Main }
