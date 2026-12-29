# =============================================================================
# restore-keycloak-database.ps1 - Replace Keycloak's database with a dump made by backup-keycloak-database, then restart Keycloak.
#
# Category  : 40-restore (Restore)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\restore-keycloak-database.ps1 --help   (or restore-keycloak-database.bat /?)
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
  restore-keycloak-database  (version 1.0.0, category 40-restore)

PURPOSE
  Replace Keycloak's database with a dump made by backup-keycloak-database,
  then restart Keycloak.

SIMPLE EXPLANATION
  A backup is like a photocopy of the store's records kept in another
  building. This script puts saved backups back into the cluster. Existing
  ones can be overwritten, so it asks first.

WHEN TO USE
  - Something was lost or broken and you have a backup.

USAGE
  Linux/macOS   ./restore-keycloak-database.sh --backup-file VALUE [OPTIONS]
  Windows       restore-keycloak-database.bat --backup-file VALUE [OPTIONS]
  PowerShell    .\restore-keycloak-database.ps1 --backup-file VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --backup-file VALUE   Database dump to restore (.dump)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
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
    ./restore-keycloak-database.sh --backup-file ./backups/keycloak/keycloak-20261228T180000Z.dump
    ./restore-keycloak-database.sh --backup-file ./backups/keycloak/keycloak-20261228T180000Z.dump --yes
  Windows
    restore-keycloak-database.bat --backup-file .\backups/keycloak/keycloak-20261228T180000Z.dump
    restore-keycloak-database.bat --backup-file .\backups/keycloak/keycloak-20261228T180000Z.dump --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  toolkit script: restore-keycloak --namespace <ns> --backup-file <backup-file> [--yes]
  [--context=<ctx>]

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: Keycloak is unavailable while the database is replaced
  and Keycloak restarts (minutes). Everyone is signed out; changes made
  since the dump are lost..
  Administrator permissions: not required.
  Everything in the current database is REPLACED: users, sessions, clients,
  realm settings.
  The dump must come from the same or an older Keycloak version; Keycloak
  upgrades the schema when it starts, never downgrades it.
  Client secrets in the database may differ from the Kubernetes Secrets
  afterwards: sync-keycloak-client-secret.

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
  - User cancellation (exit 18): the confirmation was answered with "no".

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  backup-keycloak-database, restore-keycloak, restore-postgresql,
  get-keycloak-status, sync-keycloak-client-secret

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
Initialize-Tk @{ Name = 'restore-keycloak-database'; Purpose = 'Replace Keycloak''s database with a dump made by backup-keycloak-database, then restart Keycloak.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'backup-file' 'value' '' 'file' 1 'Database dump to restore (.dump)'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $a = @('restore-keycloak', '--namespace', "$(Get-TkVal 'NS')", '--backup-file', "$($Opt['backup-file'])")
    if ($Opt['yes']) { $a += '--yes' }
    if ($true) { $a += "--context=$(Get-TkVal 'CTX')" }
    Invoke-TkCall $a
}

Start-Tk { Invoke-Main }
