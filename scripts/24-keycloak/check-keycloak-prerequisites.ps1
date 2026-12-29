# =============================================================================
# check-keycloak-prerequisites.ps1 - Check that everything Keycloak needs is in place before installing it (Secrets, database, namespace, gateway).
#
# Category  : 24-keycloak (Keycloak (installation and operation))
# Operation : read-only
# Help      : .\check-keycloak-prerequisites.ps1 --help   (or check-keycloak-prerequisites.bat /?)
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
  check-keycloak-prerequisites  (version 1.0.0, category 24-keycloak)

PURPOSE
  Check that everything Keycloak needs is in place before installing it
  (Secrets, database, namespace, gateway).

SIMPLE EXPLANATION
  Keycloak is like the employee identification office: it checks who you are
  once and hands out the badges every department trusts. This script
  inspects the Keycloak servers and tells you PASS or FAIL for each thing it
  looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-keycloak-prerequisites.sh [OPTIONS]
  Windows       check-keycloak-prerequisites.bat [OPTIONS]
  PowerShell    .\check-keycloak-prerequisites.ps1 [OPTIONS]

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
    ./check-keycloak-prerequisites.sh --namespace demo
    ./check-keycloak-prerequisites.sh --namespace demo --output json
  Windows
    check-keycloak-prerequisites.bat --namespace demo
    check-keycloak-prerequisites.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get namespace <ns> -o name
  kubectl get secret keycloak-admin -o name
  kubectl get secret keycloak-db -o name
  kubectl get namespace <ns> -o go-template=<fields>
  kubectl get secret demo-tls --namespace=<istio_gateway_namespace> -o name

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list namespace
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
  create-keycloak-admin-secret, create-postgresql-secret,
  install-postgresql, install-keycloak, enable-sidecar-injection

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
Initialize-Tk @{ Name = 'check-keycloak-prerequisites'; Purpose = 'Check that everything Keycloak needs is in place before installing it (Secrets, database, namespace, gateway).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('Keycloak prerequisites')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Public address', "https://$(Get-TkVal 'CFG.KEYCLOAK_HOST')")
    Invoke-TkCheck @('The namespace exists', 'ok', '', '6', 'The Keycloak namespace does not exist yet.', 'create-namespace', 'k', 'get', 'namespace', "$(Get-TkVal 'NS')", '-o', 'name')
    Invoke-TkCheck @('Administrator Secret keycloak-admin exists', 'ok', '', '6', 'Keycloak takes its first administrator from this Secret.', 'create-keycloak-admin-secret', 'kn', 'get', 'secret', 'keycloak-admin', '-o', 'name')
    Invoke-TkCheck @('Database Secret keycloak-db exists', 'ok', '', '6', 'Keycloak reads the database user and password from this Secret.', 'create-postgresql-secret', 'kn', 'get', 'secret', 'keycloak-db', '-o', 'name')
    Invoke-TkShow @('PostgreSQL in the cluster', 'fn', 'tk_component_state', 'postgresql')
    Invoke-TkWcheck @('PostgreSQL is installed in the cluster', 'ok', '', '6', 'No in-cluster PostgreSQL found. That is fine when you use an external database: set database.host in your values file.', 'install-postgresql', 'fn', 'tk_component_installed', 'postgresql')
    Invoke-TkShow @('Istio', 'fn', 'tk_component_state', 'istio')
    Invoke-TkWcheck @('The namespace is labelled for sidecar injection', 'nonempty', '', '20', 'Without a sidecar Keycloak is outside the mesh: the gateway reaches it in plain text and STRICT namespaces refuse its calls.', 'enable-sidecar-injection', 'ctpl', '{{if eq (index .metadata.labels "istio-injection") "enabled"}}enabled{{end}}{{with index .metadata.labels "istio.io/rev"}}{{.}}{{end}}', 'namespace', "$(Get-TkVal 'NS')")
    Invoke-TkWcheck @('The gateway TLS Secret exists', 'ok', '', '6', 'HTTPS at the gateway needs this Secret; the Keycloak hostname must be https.', 'create-gateway-tls-secret', 'k', 'get', 'secret', 'demo-tls', "--namespace=$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')", '-o', 'name')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
