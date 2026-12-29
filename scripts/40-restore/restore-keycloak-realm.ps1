# =============================================================================
# restore-keycloak-realm.ps1 - Bring realm objects (clients, roles, groups, optionally users) from an export file back into an existing realm.
#
# Category  : 40-restore (Restore)
# Operation : CHANGE (modifies resources)
# Help      : .\restore-keycloak-realm.ps1 --help   (or restore-keycloak-realm.bat /?)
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
  restore-keycloak-realm  (version 1.0.0, category 40-restore)

PURPOSE
  Bring realm objects (clients, roles, groups, optionally users) from an
  export file back into an existing realm.

SIMPLE EXPLANATION
  A backup is like a photocopy of the store's records kept in another
  building. This script puts saved backups back into the cluster. Existing
  ones can be overwritten, so it asks first.

WHEN TO USE
  - Something was lost or broken and you have a backup.

USAGE
  Linux/macOS   ./restore-keycloak-realm.sh --file VALUE [OPTIONS]
  Windows       restore-keycloak-realm.bat --file VALUE [OPTIONS]
  PowerShell    .\restore-keycloak-realm.ps1 --file VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --file VALUE          Export file made by backup-keycloak-realm or
                        export-keycloak-realm

OPTIONAL ARGUMENTS
  --realm VALUE         Realm to import into [default: profile
                        KEYCLOAK_REALM]
  --if-exists VALUE     What to do with objects that already exist [default:
                        SKIP]
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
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
    ./restore-keycloak-realm.sh --file ./backups/keycloak/realm-demorealm-20261228T180000Z/demorealm-realm.json --dry-run
    ./restore-keycloak-realm.sh --file ./backups/keycloak/realm-demorealm-20261228T180000Z/demorealm-realm.json --if-exists OVERWRITE --yes
  Windows
    restore-keycloak-realm.bat --file .\backups/keycloak/realm-demorealm-20261228T180000Z/demorealm-realm.json --dry-run
    restore-keycloak-realm.bat --file .\backups/keycloak/realm-demorealm-20261228T180000Z/demorealm-realm.json --if-exists OVERWRITE --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  toolkit script: import-keycloak-realm --namespace <ns> --realm <realm> --file <file> --if-exists
  <if-exists> [--dry-run] [--yes] [--context=<ctx>]

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.
  This is Keycloak's 'partial import' into a realm that exists. For an
  identical copy of Keycloak - with users, passwords and sessions - restore
  its database (restore-keycloak-database).
  The toolkit's own realm is better recreated from code:
  install-keycloak-realm.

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  backup-keycloak-realm, import-keycloak-realm, restore-keycloak-database,
  sync-keycloak-client-secret, install-keycloak-realm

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
Initialize-Tk @{ Name = 'restore-keycloak-realm'; Purpose = 'Bring realm objects (clients, roles, groups, optionally users) from an export file back into an existing realm.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'file' 'value' '' 'file' 1 'Export file made by backup-keycloak-realm or export-keycloak-realm'
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'str' 0 'Realm to import into'
Add-TkArg 'if-exists' 'value' 'SKIP' 'enum:SKIP,OVERWRITE,FAIL' 0 'What to do with objects that already exist'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $a = @('import-keycloak-realm', '--namespace', "$(Get-TkVal 'NS')", '--realm', "$($Opt['realm'])", '--file', "$($Opt['file'])", '--if-exists', "$($Opt['if-exists'])")
    if ($Opt['dry-run']) { $a += '--dry-run' }
    if ($Opt['yes']) { $a += '--yes' }
    if ($true) { $a += "--context=$(Get-TkVal 'CTX')" }
    Invoke-TkCall $a
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Client secrets are not part of an export. Set them from the Kubernetes Secrets: sync-keycloak-client-secret.')
        Invoke-TkNote @('Users from an export have no passwords: reset-keycloak-password, or restore the database instead.')
    }
}

Start-Tk { Invoke-Main }
