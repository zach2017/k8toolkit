# =============================================================================
# check-postgresql-readiness.ps1 - Check that PostgreSQL is up and answers SQL, and that the Keycloak database and user exist.
#
# Category  : 28-postgresql (PostgreSQL (database for Keycloak))
# Operation : read-only
# Help      : .\check-postgresql-readiness.ps1 --help   (or check-postgresql-readiness.bat /?)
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
  check-postgresql-readiness  (version 1.0.0, category 28-postgresql)

PURPOSE
  Check that PostgreSQL is up and answers SQL, and that the Keycloak
  database and user exist.

SIMPLE EXPLANATION
  PostgreSQL is like the store's permanent ledger: sales and stock records
  that must never be lost. This script inspects the PostgreSQL databases and
  tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-postgresql-readiness.sh [OPTIONS]
  Windows       check-postgresql-readiness.bat [OPTIONS]
  PowerShell    .\check-postgresql-readiness.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --database VALUE      Database name [default: profile POSTGRES_DATABASE]
  --username VALUE      Application database user that should exist
                        [default: keycloak]
  --namespace VALUE     Namespace of the component (default: profile value
                        POSTGRES_NAMESPACE)
  --fail-on-warning     Return exit code 20 when warnings are found
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text, json, yaml, csv, markdown, html
                        (default: profile value, else text)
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
    ./check-postgresql-readiness.sh
    ./check-postgresql-readiness.sh --database keycloak --username keycloak --output json
  Windows
    check-postgresql-readiness.bat
    check-postgresql-readiness.bat --database keycloak --username keycloak --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pods --selector=app.kubernetes.io/name=postgresql -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Runs psql inside the database pod (kubectl exec) through the local socket.
  Needs the pods/exec permission in the database namespace.
  These checks run as the superuser through the local socket. Whether
  Keycloak's PASSWORD is right is tested from Keycloak's side:
  check-keycloak-database.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pods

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
  get-postgresql-status, check-postgresql-connectivity,
  create-postgresql-database, check-keycloak-database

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
Initialize-Tk @{ Name = 'check-postgresql-readiness'; Purpose = 'Check that PostgreSQL is up and answers SQL, and that the Keycloak database and user exist.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'database' 'value' '@CFG:POSTGRES_DATABASE' 'name' 0 'Database name'
Add-TkArg 'username' 'value' 'keycloak' 'name' 0 'Application database user that should exist'
Add-TkArg 'namespace' 'value' '@CFG:POSTGRES_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value POSTGRES_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_not_ready_pods = (@'
{{range .items}}{{$n := .metadata.name}}{{if eq .status.phase "Running"}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}} is Running but not Ready{{"\n"}}{{end}}{{end}}{{else if ne .status.phase "Succeeded"}}{{$n}} is {{.status.phase}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('PostgreSQL readiness')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkCheck @('The database pod is ready', 'empty', '', '15', 'The pod is not ready (the readiness probe runs pg_isready).', 'get-postgresql-pods get-postgresql-logs', 'tpl', $Tpl_not_ready_pods, 'pods', '--selector=app.kubernetes.io/name=postgresql')
    Invoke-TkCheck @('The server answers a query', 'eq', '1', '15', 'No answer to SELECT 1.', 'get-postgresql-logs', 'fn', 'tk_pg', "$(Get-TkVal 'NS')", 'postgres', 'SELECT 1')
    Invoke-TkCheck @("Database $($Opt['database']) exists", 'eq', '1', '6', 'The database is missing. The chart creates it only on the first start of an EMPTY data folder.', 'create-postgresql-database', 'fn', 'tk_pg', "$(Get-TkVal 'NS')", 'postgres', 'SELECT 1 FROM pg_database WHERE datname = :''db''', "db=$($Opt['database'])")
    Invoke-TkCheck @("User $($Opt['username']) exists and may log in", 'eq', '1', '6', 'The database user is missing or cannot log in.', 'create-postgresql-user', 'fn', 'tk_pg', "$(Get-TkVal 'NS')", 'postgres', 'SELECT 1 FROM pg_roles WHERE rolname = :''role'' AND rolcanlogin', "role=$($Opt['username'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
