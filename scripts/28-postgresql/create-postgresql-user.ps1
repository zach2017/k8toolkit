# =============================================================================
# create-postgresql-user.ps1 - Create a database user that can log in, with a password from a file, a Kubernetes Secret or a hidden prompt.
#
# Category  : 28-postgresql (PostgreSQL (database for Keycloak))
# Operation : CHANGE (modifies resources)
# Help      : .\create-postgresql-user.ps1 --help   (or create-postgresql-user.bat /?)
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
  create-postgresql-user  (version 1.0.0, category 28-postgresql)

PURPOSE
  Create a database user that can log in, with a password from a file, a
  Kubernetes Secret or a hidden prompt.

SIMPLE EXPLANATION
  PostgreSQL is like the store's permanent ledger: sales and stock records
  that must never be lost. This script creates new PostgreSQL databases from
  the options you give it.

WHEN TO USE
  - You need a new PostgreSQL database.

USAGE
  Linux/macOS   ./create-postgresql-user.sh --username VALUE [OPTIONS]
  Windows       create-postgresql-user.bat --username VALUE [OPTIONS]
  PowerShell    .\create-postgresql-user.ps1 --username VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --username VALUE      Name of the new database user

OPTIONAL ARGUMENTS
  --password-file VALUE File that holds the password (first line)
  --from-secret VALUE   Take the password from this Kubernetes Secret in the
                        database namespace
  --secret-key VALUE    Key inside that Secret [default: password]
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
    ./create-postgresql-user.sh --username shop --password-file ./secrets/shop-db-password.txt --dry-run
    ./create-postgresql-user.sh --username shop --from-secret shop-db --secret-key password
  Windows
    create-postgresql-user.bat --username shop --password-file .\secrets/shop-db-password.txt --dry-run
    create-postgresql-user.bat --username shop --from-secret shop-db --secret-key password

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
  The password reaches psql on standard input, inside an ALTER ROLE
  statement; PostgreSQL stores only a salted hash (SCRAM-SHA-256).
  The new user has no rights on any database yet:
  grant-postgresql-permissions.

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
  create-postgresql-database, grant-postgresql-permissions,
  rotate-postgresql-password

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
Initialize-Tk @{ Name = 'create-postgresql-user'; Purpose = 'Create a database user that can log in, with a password from a file, a Kubernetes Secret or a hidden prompt.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'username' 'value' '' 'name' 1 'Name of the new database user'
Add-TkArg 'password-file' 'value' '' 'file' 0 'File that holds the password (first line)'
Add-TkArg 'from-secret' 'value' '' 'k8sname' 0 'Take the password from this Kubernetes Secret in the database namespace'
Add-TkArg 'secret-key' 'value' 'password' 'str' 0 'Key inside that Secret'
Add-TkArg 'namespace' 'value' '@CFG:POSTGRES_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value POSTGRES_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['ref'] = ''
    if ($Opt['from-secret']) {
        $Opt['ref'] = "$(Get-TkVal 'NS')/$($Opt['from-secret'])"
    }
    $Opt['have'] = Get-TkValueTry @('fn', 'tk_pg', "$(Get-TkVal 'NS')", 'postgres', 'SELECT 1 FROM pg_roles WHERE rolname = :''role''', "role=$($Opt['username'])")
    if ($Opt['have']) {
        Invoke-TkNote @("User $($Opt['username']) already exists. Nothing was changed; the password was NOT reset (use rotate-postgresql-password).")
    } else {
        Invoke-TkPgRun @("$(Get-TkVal 'NS')", 'postgres', 'CREATE ROLE :"role" LOGIN', "role=$($Opt['username'])")
        Invoke-TkPgPassword @("$(Get-TkVal 'NS')", "$($Opt['username'])", "$($Opt['password-file'])", "$($Opt['ref'])", "$($Opt['secret-key'])")
        if (-not $Opt['dry-run']) {
            Invoke-TkNote @("User $($Opt['username']) was created.")
        }
    }
}

Start-Tk { Invoke-Main }
