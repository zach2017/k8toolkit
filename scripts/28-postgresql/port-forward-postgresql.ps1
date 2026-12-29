# =============================================================================
# port-forward-postgresql.ps1 - Forward a local port to PostgreSQL for a database tool on this computer (debugging only).
#
# Category  : 28-postgresql (PostgreSQL (database for Keycloak))
# Operation : local (no cluster change)
# Help      : .\port-forward-postgresql.ps1 --help   (or port-forward-postgresql.bat /?)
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
  port-forward-postgresql  (version 1.0.0, category 28-postgresql)

PURPOSE
  Forward a local port to PostgreSQL for a database tool on this computer
  (debugging only).

SIMPLE EXPLANATION
  PostgreSQL is like the store's permanent ledger: sales and stock records
  that must never be lost. This script opens a temporary tunnel from this
  computer to something inside the cluster.

WHEN TO USE
  - You need to reach an internal port without exposing it.

USAGE
  Linux/macOS   ./port-forward-postgresql.sh [OPTIONS]
  Windows       port-forward-postgresql.bat [OPTIONS]
  PowerShell    .\port-forward-postgresql.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --local-port VALUE    Port on this computer [default: 5432]
  --address VALUE       Local address to listen on [default: 127.0.0.1]
  --namespace VALUE     Namespace of the component (default: profile value
                        POSTGRES_NAMESPACE)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text (default: profile value, else
                        text)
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
    ./port-forward-postgresql.sh
    ./port-forward-postgresql.sh --local-port 15432
  Windows
    port-forward-postgresql.bat
    port-forward-postgresql.bat --local-port 15432

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl port-forward --namespace=<ns> --address=<address> service/postgresql <local-port>:5432

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A port-forward goes through the API server and bypasses NetworkPolicies:
  anyone who may port-forward in this namespace can reach the database.
  Restrict that permission.
  The connection from your tool to localhost is not encrypted by PostgreSQL
  unless the server has TLS configured; the tunnel to the cluster is.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  create pods/portforward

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
  get-postgresql-service, check-postgresql-readiness, port-forward-service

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
Initialize-Tk @{ Name = 'port-forward-postgresql'; Purpose = 'Forward a local port to PostgreSQL for a database tool on this computer (debugging only).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'local-port' 'value' '5432' 'port' 0 'Port on this computer'
Add-TkArg 'address' 'value' '127.0.0.1' 'str' 0 'Local address to listen on'
Add-TkArg 'namespace' 'value' '@CFG:POSTGRES_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value POSTGRES_NAMESPACE)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ("$($Opt['address'])" -ceq '0.0.0.0') {
        Invoke-TkWarn @('Listening on 0.0.0.0 opens the database to every computer on your network.')
    }
    Invoke-TkNote @("Forwarding localhost:$($Opt['local-port']) to service/postgresql:5432 in namespace $(Get-TkVal 'NS'). Stop with Ctrl+C.")
    Invoke-TkNote @('Connect with a client and the application user; you need the password from the Secret postgresql-auth (read it yourself, on purpose).')
    Invoke-TkKstream @('port-forward', "--namespace=$(Get-TkVal 'NS')", "--address=$($Opt['address'])", 'service/postgresql', "$($Opt['local-port']):5432")
}

Start-Tk { Invoke-Main } -Direct
