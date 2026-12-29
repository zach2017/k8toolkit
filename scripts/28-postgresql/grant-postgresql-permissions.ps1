# =============================================================================
# grant-postgresql-permissions.ps1 - Give a user full rights on one database (connect, create objects in the public schema).
#
# Category  : 28-postgresql (PostgreSQL (database for Keycloak))
# Operation : CHANGE (modifies resources)
# Help      : .\grant-postgresql-permissions.ps1 --help   (or grant-postgresql-permissions.bat /?)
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
  grant-postgresql-permissions  (version 1.0.0, category 28-postgresql)

PURPOSE
  Give a user full rights on one database (connect, create objects in the
  public schema).

SIMPLE EXPLANATION
  PostgreSQL is like the store's permanent ledger: sales and stock records
  that must never be lost. This script works with PostgreSQL databases.

WHEN TO USE
  - You need to work with PostgreSQL databases.

USAGE
  Linux/macOS   ./grant-postgresql-permissions.sh --database VALUE --username VALUE [OPTIONS]
  Windows       grant-postgresql-permissions.bat --database VALUE --username VALUE [OPTIONS]
  PowerShell    .\grant-postgresql-permissions.ps1 --database VALUE --username VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --database VALUE      Database
  --username VALUE      Database user who receives the rights

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace of the component (default: profile value
                        POSTGRES_NAMESPACE)
  --dry-run             Preview the change without applying it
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
    ./grant-postgresql-permissions.sh --database shop --username shop --dry-run
    ./grant-postgresql-permissions.sh --database shop --username shop
  Windows
    grant-postgresql-permissions.bat --database shop --username shop --dry-run
    grant-postgresql-permissions.bat --database shop --username shop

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
  Possible downtime: none.
  Administrator permissions: not required.
  Runs psql inside the database pod (kubectl exec) through the local socket.
  Needs the pods/exec permission in the database namespace.
  psql has no dry run: --dry-run prints the statement that WOULD run and
  changes nothing.
  Since PostgreSQL 15 ordinary users may no longer create tables in the
  'public' schema by default; the second statement allows it for this user.
  The rights cover ONE database. The user gets no access to other databases
  and no administrator rights.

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
  create-postgresql-user, create-postgresql-database,
  list-postgresql-databases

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
Initialize-Tk @{ Name = 'grant-postgresql-permissions'; Purpose = 'Give a user full rights on one database (connect, create objects in the public schema).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'database' 'value' '' 'name' 1 'Database'
Add-TkArg 'username' 'value' '' 'name' 1 'Database user who receives the rights'
Add-TkArg 'namespace' 'value' '@CFG:POSTGRES_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value POSTGRES_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkPgRun @("$(Get-TkVal 'NS')", 'postgres', 'GRANT ALL PRIVILEGES ON DATABASE :"db" TO :"role"', "db=$($Opt['database'])", "role=$($Opt['username'])")
    Invoke-TkPgRun @("$(Get-TkVal 'NS')", "$($Opt['database'])", 'GRANT ALL ON SCHEMA public TO :"role"', "role=$($Opt['username'])")
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("User $($Opt['username']) has full rights on database $($Opt['database']).")
    }
}

Start-Tk { Invoke-Main }
