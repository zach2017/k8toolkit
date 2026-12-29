# =============================================================================
# check-postgresql-connectivity.ps1 - Check from another namespace that the PostgreSQL Service resolves and its port accepts connections.
#
# Category  : 28-postgresql (PostgreSQL (database for Keycloak))
# Operation : read-only
# Help      : .\check-postgresql-connectivity.ps1 --help   (or check-postgresql-connectivity.bat /?)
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
  check-postgresql-connectivity  (version 1.0.0, category 28-postgresql)

PURPOSE
  Check from another namespace that the PostgreSQL Service resolves and its
  port accepts connections.

SIMPLE EXPLANATION
  PostgreSQL is like the store's permanent ledger: sales and stock records
  that must never be lost. This script inspects the PostgreSQL databases and
  tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-postgresql-connectivity.sh [OPTIONS]
  Windows       check-postgresql-connectivity.bat [OPTIONS]
  PowerShell    .\check-postgresql-connectivity.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --from-namespace VALUE
                        Namespace to test from (where the client runs)
                        [default: profile KEYCLOAK_NAMESPACE]
  --from-pod VALUE      Test pod in that namespace (deploy-curl-test-pod)
                        [default: profile TEST_POD_NAME]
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
    ./check-postgresql-connectivity.sh
    ./check-postgresql-connectivity.sh --from-namespace identity --from-pod tk-curl-test
  Windows
    check-postgresql-connectivity.bat
    check-postgresql-connectivity.bat --from-namespace identity --from-pod tk-curl-test

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get endpointslices.discovery.k8s.io --selector=kubernetes.io/service-name=postgresql -o
  go-template=<fields>
  kubectl get pod <from-pod> --namespace=<from-namespace> -o go-template=<fields>
  kubectl exec <from-pod> --namespace=<from-namespace> -- nslookup <host>
  kubectl exec <from-pod> --namespace=<from-namespace> -- nc -z -w 5 <host> 5432

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Tests the NETWORK path only: name, route and port. It does not sign in.
  A test from a namespace the NetworkPolicy does not admit is EXPECTED to
  fail at the last step - that is the policy working.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list endpointslices
  create pods/exec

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
  check-postgresql-readiness, check-keycloak-database, deploy-curl-test-pod,
  get-network-policies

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
Initialize-Tk @{ Name = 'check-postgresql-connectivity'; Purpose = 'Check from another namespace that the PostgreSQL Service resolves and its port accepts connections.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'from-namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace to test from (where the client runs)'
Add-TkArg 'from-pod' 'value' '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod in that namespace (deploy-curl-test-pod)'
Add-TkArg 'namespace' 'value' '@CFG:POSTGRES_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value POSTGRES_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['host'] = "postgresql.$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN')"
    Invoke-TkReport @('PostgreSQL connectivity')
    Invoke-TkField @('From', "pod $($Opt['from-pod']) in namespace $($Opt['from-namespace'])")
    Invoke-TkField @('To', "$($Opt['host']):5432")
    Invoke-TkCheck @('The Service has a ready endpoint', 'nonempty', '', '15', 'No ready pod behind the Service.', 'get-postgresql-status', 'tpl', '{{range .items}}{{range .endpoints}}{{if .conditions.ready}}{{range .addresses}}{{.}} {{end}}{{end}}{{end}}{{end}}', 'endpointslices.discovery.k8s.io', '--selector=kubernetes.io/service-name=postgresql')
    Invoke-TkCheck @('The test pod is Ready', 'eq', 'True', '6', "The test pod is missing or not Ready. Create it: deploy-curl-test-pod --namespace $($Opt['from-namespace'])", 'deploy-curl-test-pod', 'ktpl', '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}', 'get', 'pod', "$($Opt['from-pod'])", "--namespace=$($Opt['from-namespace'])")
    Invoke-TkCheck @('The name resolves from that namespace', 'ok', '', '11', 'The Service name does not resolve.', 'check-dns-resolution check-core-dns', 'k', 'exec', "$($Opt['from-pod'])", "--namespace=$($Opt['from-namespace'])", '--', 'nslookup', "$($Opt['host'])")
    Invoke-TkCheck @('Port 5432 accepts a TCP connection', 'ok', '', '11', 'The port does not answer. A NetworkPolicy may only admit certain namespaces (the chart admits the Keycloak namespace), or the pod is down.', 'get-network-policies check-network-policy get-postgresql-status', 'k', 'exec', "$($Opt['from-pod'])", "--namespace=$($Opt['from-namespace'])", '--', 'nc', '-z', '-w', '5', "$($Opt['host'])", '5432')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
