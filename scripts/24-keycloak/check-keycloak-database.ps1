# =============================================================================
# check-keycloak-database.ps1 - Check Keycloak's database connection - Secret, address, reachability from the pod and Keycloak's own health check.
#
# Category  : 24-keycloak (Keycloak (installation and operation))
# Operation : read-only
# Help      : .\check-keycloak-database.ps1 --help   (or check-keycloak-database.bat /?)
#
# Generated from registry/24-keycloak.yaml by tools/generate.py.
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
  check-keycloak-database  (version 1.0.0, category 24-keycloak)

PURPOSE
  Check Keycloak's database connection - Secret, address, reachability from
  the pod and Keycloak's own health check.

SIMPLE EXPLANATION
  Keycloak is like the employee identification office: it checks who you are
  once and hands out the badges every department trusts. This script
  inspects the Keycloak servers and tells you PASS or FAIL for each thing it
  looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-keycloak-database.sh [OPTIONS]
  Windows       check-keycloak-database.bat [OPTIONS]
  PowerShell    .\check-keycloak-database.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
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
    ./check-keycloak-database.sh
    ./check-keycloak-database.sh --output json
  Windows
    check-keycloak-database.bat
    check-keycloak-database.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get statefulsets --selector=app.kubernetes.io/name=keycloak -o go-template=<fields>
  kubectl get secret keycloak-db -o name
  kubectl get secret keycloak-db -o go-template=<fields>
  kubectl logs --selector=app.kubernetes.io/name=keycloak --container=keycloak --tail=2000

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Runs the helper kc-admin.sh inside the Keycloak pod (kubectl exec). Needs
  the pods/exec permission in the Keycloak namespace.
  The TCP test assumes the in-cluster PostgreSQL of this toolkit. With an
  external database the address line above shows where Keycloak really
  connects.
  The password itself is never read or shown.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list statefulsets
  get on the non-resource URL /version
  get, list secret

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
  check-postgresql-readiness, check-postgresql-connectivity,
  get-keycloak-logs, create-postgresql-secret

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
  https://www.keycloak.org/server/configuration-production
  https://www.keycloak.org/server/hostname
  https://www.keycloak.org/server/reverseproxy
  https://www.keycloak.org/observability/health
============================================================
'@
Initialize-Tk @{ Name = 'check-keycloak-database'; Purpose = 'Check Keycloak''s database connection - Secret, address, reachability from the pod and Keycloak''s own health check.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['dburl'] = Get-TkValueTry @('tpl', '{{range .items}}{{range .spec.template.spec.containers}}{{range .env}}{{if eq .name "KC_DB_URL"}}{{.value}}{{end}}{{end}}{{end}}{{end}}', 'statefulsets', '--selector=app.kubernetes.io/name=keycloak')
    $Opt['dbhost'] = "postgresql.$(Get-TkVal 'CFG.POSTGRES_NAMESPACE').svc.$(Get-TkVal 'DOMAIN')"
    Invoke-TkReport @('Keycloak database check')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Database address (KC_DB_URL)', "$($Opt['dburl'])")
    Invoke-TkCheck @('The database Secret keycloak-db exists', 'ok', '', '6', 'Keycloak cannot start without its database credentials.', 'create-postgresql-secret', 'kn', 'get', 'secret', 'keycloak-db', '-o', 'name')
    Invoke-TkCheck @('The Secret has the keys username and password', 'eq', 'password username', '8', 'The Secret must contain exactly these keys.', 'create-postgresql-secret get-secret-keys', 'tpl', '{{range $k, $v := .data}}{{$k}} {{end}}', 'secret', 'keycloak-db')
    Invoke-TkCheck @('The database port is reachable from the Keycloak pod', 'eq', 'open', '11', "The Keycloak pod cannot open a TCP connection to $($Opt['dbhost']):5432. Check the Service, NetworkPolicies and, when the database is outside the mesh, that no policy forces mutual TLS on that call.", 'check-postgresql-readiness get-network-policies diagnose-mtls', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'tcp-check', "$($Opt['dbhost'])", '5432')
    Invoke-TkCheck @('Keycloak''s own health check reports the database UP', 'match', '"status": *"UP"', '15', 'Keycloak cannot use its database (wrong password, missing database, or the server is down).', 'get-keycloak-logs check-postgresql-connectivity', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'health', 'ready')
    Invoke-TkWcheck @('No database errors in the Keycloak log', 'empty', '', '20', 'The log shows database problems.', 'get-keycloak-logs get-postgresql-logs', 'last', '10', 'grep', '(password authentication failed|Connection refused|JDBC|SQLException|could not connect|Acquisition timeout)', 'kn', 'logs', '--selector=app.kubernetes.io/name=keycloak', '--container=keycloak', '--tail=2000')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
