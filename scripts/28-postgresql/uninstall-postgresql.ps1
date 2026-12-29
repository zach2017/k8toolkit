# =============================================================================
# uninstall-postgresql.ps1 - Remove the PostgreSQL release. The data volume is kept unless --delete-data is given.
#
# Category  : 28-postgresql (PostgreSQL (database for Keycloak))
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\uninstall-postgresql.ps1 --help   (or uninstall-postgresql.bat /?)
#
# Generated from registry/28-postgresql.yaml by tools/generate.py.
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
  uninstall-postgresql  (version 1.0.0, category 28-postgresql)

PURPOSE
  Remove the PostgreSQL release. The data volume is kept unless
  --delete-data is given.

SIMPLE EXPLANATION
  PostgreSQL is like the store's permanent ledger: sales and stock records
  that must never be lost. This script removes the PostgreSQL databases from
  the cluster after asking for confirmation.

WHEN TO USE
  - The component is no longer needed.
  - You are cleaning up a demonstration.

USAGE
  Linux/macOS   ./uninstall-postgresql.sh [OPTIONS]
  Windows       uninstall-postgresql.bat [OPTIONS]
  PowerShell    .\uninstall-postgresql.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --delete-data         Also delete the PersistentVolumeClaim: every
                        database, including all Keycloak realms and users,
                        is gone for good
  --namespace VALUE     Namespace of the component (default: profile value
                        POSTGRES_NAMESPACE)
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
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
    ./uninstall-postgresql.sh --dry-run
    ./uninstall-postgresql.sh --yes
    ./uninstall-postgresql.sh --delete-data --dry-run
  Windows
    uninstall-postgresql.bat --dry-run
    uninstall-postgresql.bat --yes
    uninstall-postgresql.bat --delete-data --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm uninstall <release> --namespace <ns> --wait
  kubectl delete persistentvolumeclaims --selector=app.kubernetes.io/name=postgresql (adds
  --dry-run=server with --dry-run)

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: Keycloak loses its database at once and stops working
  until a database is available again..
  Administrator permissions: not required.
  The data lives on a PersistentVolume. Removing the Helm release keeps the
  PersistentVolumeClaim; the data is only deleted when you delete the claim
  on purpose.
  Take a backup first: backup-postgresql.
  The Secrets postgresql-auth and keycloak-db are kept. With --delete-data
  and a later fresh installation, the passwords in the Secrets are used to
  initialise the new, empty database.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  delete on everything the release created; delete secrets (Helm release
  records)
  delete persistentvolumeclaims

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Helm failure (exit 13): the chart or release operation failed.
  - User cancellation (exit 18): the confirmation was answered with "no".

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  backup-postgresql, install-postgresql, uninstall-keycloak,
  get-postgresql-storage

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
  docs/19-Keycloak-Installation.md
  https://www.postgresql.org/docs/18/index.html
  https://hub.docker.com/_/postgres
  https://www.keycloak.org/server/db
============================================================
'@
Initialize-Tk @{ Name = 'uninstall-postgresql'; Purpose = 'Remove the PostgreSQL release. The data volume is kept unless --delete-data is given.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'delete-data' 'flag' '' '' 0 'Also delete the PersistentVolumeClaim: every database, including all Keycloak realms and users, is gone for good'
Add-TkArg 'namespace' 'value' '@CFG:POSTGRES_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value POSTGRES_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkHelmUninstall @("$(Get-TkVal 'VER.postgresql.release')", "$(Get-TkVal 'NS')")
    if ($Opt['delete-data']) {
        Invoke-TkConfirmName @('postgresql', 'Deleting the data volume destroys EVERY database of this PostgreSQL, including all Keycloak realms, users and sessions. There is no undo.')
        $Opt['yes'] = 'true'
        Invoke-TkDestroy @('Delete the PersistentVolumeClaims of PostgreSQL (all data)', 'delete', 'persistentvolumeclaims', '--selector=app.kubernetes.io/name=postgresql')
    } else {
        Invoke-TkNote @('The data volume claim was kept. A new install-postgresql finds the old data again.')
        Invoke-TkNote @('To delete the data too, run this script again with --delete-data (it asks you to type ''postgresql'').')
    }
}

Start-Tk { Invoke-Main }
