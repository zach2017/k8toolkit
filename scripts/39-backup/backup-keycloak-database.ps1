# =============================================================================
# backup-keycloak-database.ps1 - Dump Keycloak's PostgreSQL database into a local file - the complete, restorable state of Keycloak.
#
# Category  : 39-backup (Backup)
# Operation : read-only
# Help      : .\backup-keycloak-database.ps1 --help   (or backup-keycloak-database.bat /?)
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
  backup-keycloak-database  (version 1.0.0, category 39-backup)

PURPOSE
  Dump Keycloak's PostgreSQL database into a local file - the complete,
  restorable state of Keycloak.

SIMPLE EXPLANATION
  A backup is like a photocopy of the store's records kept in another
  building. This script saves a copy of the backups to files on this
  computer. It reads from the cluster and does not change it.

WHEN TO USE
  - Before a risky change.
  - On a schedule.

USAGE
  Linux/macOS   ./backup-keycloak-database.sh [OPTIONS]
  Windows       backup-keycloak-database.bat [OPTIONS]
  PowerShell    .\backup-keycloak-database.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --database VALUE      Database name [default: profile POSTGRES_DATABASE]
  --output-dir VALUE    Folder for the dump file [default:
                        ./backups/keycloak]
  --namespace VALUE     Namespace of the component (default: profile value
                        POSTGRES_NAMESPACE)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./backup-keycloak-database.sh
    ./backup-keycloak-database.sh --output-dir /mnt/backups/keycloak
  Windows
    backup-keycloak-database.bat
    backup-keycloak-database.bat --output-dir /mnt/backups/keycloak

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  toolkit script: backup-postgresql --namespace <ns> --database <database> --output-dir <output-dir>
  [--context=<ctx>]

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  This is a DATA backup (pg_dump, custom format), not a manifest backup.
  Restore it with restore-keycloak-database.
  The dump is taken while Keycloak runs; pg_dump gives a consistent picture
  of one moment.
  The file is written with owner-only permissions. The toolkit does not
  encrypt it: use your organisation's encrypted storage.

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
  backup-postgresql, restore-keycloak-database, backup-keycloak-realm,
  backup-keycloak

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
Initialize-Tk @{ Name = 'backup-keycloak-database'; Purpose = 'Dump Keycloak''s PostgreSQL database into a local file - the complete, restorable state of Keycloak.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'database' 'value' '@CFG:POSTGRES_DATABASE' 'str' 0 'Database name'
Add-TkArg 'output-dir' 'value' './backups/keycloak' 'path' 0 'Folder for the dump file'
Add-TkArg 'namespace' 'value' '@CFG:POSTGRES_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value POSTGRES_NAMESPACE)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $a = @('backup-postgresql', '--namespace', "$(Get-TkVal 'NS')", '--database', "$($Opt['database'])", '--output-dir', "$($Opt['output-dir'])")
    if ($true) { $a += "--context=$(Get-TkVal 'CTX')" }
    Invoke-TkCall $a
    Invoke-TkWarn @('The dump contains password hashes, client secrets and personal data of every user. Store it encrypted and restrict who can read it.')
}

Start-Tk { Invoke-Main }
