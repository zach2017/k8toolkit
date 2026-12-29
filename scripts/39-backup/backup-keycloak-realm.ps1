# =============================================================================
# backup-keycloak-realm.ps1 - Export a Keycloak realm's configuration (settings, clients without secrets, roles, groups) into the backup folder.
#
# Category  : 39-backup (Backup)
# Operation : read-only
# Help      : .\backup-keycloak-realm.ps1 --help   (or backup-keycloak-realm.bat /?)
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
  backup-keycloak-realm  (version 1.0.0, category 39-backup)

PURPOSE
  Export a Keycloak realm's configuration (settings, clients without
  secrets, roles, groups) into the backup folder.

SIMPLE EXPLANATION
  A backup is like a photocopy of the store's records kept in another
  building. This script saves a copy of the backups to files on this
  computer. It reads from the cluster and does not change it.

WHEN TO USE
  - Before a risky change.
  - On a schedule.

USAGE
  Linux/macOS   ./backup-keycloak-realm.sh [OPTIONS]
  Windows       backup-keycloak-realm.bat [OPTIONS]
  PowerShell    .\backup-keycloak-realm.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --realm VALUE         Realm to export [default: profile KEYCLOAK_REALM]
  --output-dir VALUE    Folder for the export files [default:
                        ./backups/keycloak]
  --include-users       Also export the user list (names and attributes,
                        never passwords)
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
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
    ./backup-keycloak-realm.sh
    ./backup-keycloak-realm.sh --realm demorealm --include-users
  Windows
    backup-keycloak-realm.bat
    backup-keycloak-realm.bat --realm demorealm --include-users

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  toolkit script: export-keycloak-realm --namespace <ns> --realm <realm> --output-dir
  <output-dir>/realm-<realm>-<stamp> [--include-users] [--context=<ctx>]

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Client secrets are replaced by ********** by Keycloak itself. After a
  restore, set them again from the Kubernetes Secrets
  (sync-keycloak-client-secret).
  For a complete, restorable copy of Keycloak - users, credentials, sessions
  - back up its database.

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
  export-keycloak-realm, backup-keycloak-database, restore-keycloak-realm,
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
Initialize-Tk @{ Name = 'backup-keycloak-realm'; Purpose = 'Export a Keycloak realm''s configuration (settings, clients without secrets, roles, groups) into the backup folder.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'str' 0 'Realm to export'
Add-TkArg 'output-dir' 'value' './backups/keycloak' 'path' 0 'Folder for the export files'
Add-TkArg 'include-users' 'flag' '' '' 0 'Also export the user list (names and attributes, never passwords)'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $a = @('export-keycloak-realm', '--namespace', "$(Get-TkVal 'NS')", '--realm', "$($Opt['realm'])", '--output-dir', "$($Opt['output-dir'])/realm-$($Opt['realm'])-$(Get-TkVal 'STAMP')")
    if ($Opt['include-users']) { $a += '--include-users' }
    if ($true) { $a += "--context=$(Get-TkVal 'CTX')" }
    Invoke-TkCall $a
    Invoke-TkNote @('This is a configuration export. Users'' passwords, sessions and client secrets are NOT in it: they live in the database (backup-keycloak-database) and in Kubernetes Secrets.')
}

Start-Tk { Invoke-Main }
