# =============================================================================
# get-keycloak-service.ps1 - List the Keycloak Services with type, ports and the pod addresses behind them.
#
# Category  : 24-keycloak (Keycloak (installation and operation))
# Operation : read-only
# Help      : .\get-keycloak-service.ps1 --help   (or get-keycloak-service.bat /?)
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
  get-keycloak-service  (version 1.0.0, category 24-keycloak)

PURPOSE
  List the Keycloak Services with type, ports and the pod addresses behind
  them.

SIMPLE EXPLANATION
  Keycloak is like the employee identification office: it checks who you are
  once and hands out the badges every department trusts. This script reads
  the current Keycloak servers and shows them, so you can see what exists
  and how it is doing.

WHEN TO USE
  - You want to see the current Keycloak servers.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-keycloak-service.sh [OPTIONS]
  Windows       get-keycloak-service.bat [OPTIONS]
  PowerShell    .\get-keycloak-service.ps1 [OPTIONS]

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
    ./get-keycloak-service.sh --namespace demo
    ./get-keycloak-service.sh --namespace demo --output json
  Windows
    get-keycloak-service.bat --namespace demo
    get-keycloak-service.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get services --selector=app.kubernetes.io/name=keycloak -o go-template=<fields>
  kubectl get endpointslices.discovery.k8s.io --selector=kubernetes.io/service-name=keycloak -o
  go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Port names matter to Istio: 'http' (8080) is the port routes point to,
  'http-management' (9000) serves health and metrics, 'tcp-jgroups' (7800,
  headless Service) is the cache traffic between replicas.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list services
  get, list endpointslices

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
  get-keycloak-status, get-service-endpoints, port-forward-keycloak,
  check-keycloak-discovery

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
Initialize-Tk @{ Name = 'get-keycloak-service'; Purpose = 'List the Keycloak Services with type, ports and the pod addresses behind them.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('Keycloak Services')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkShow @('Services (name, type, ports)', 'tpl', '{{range .items}}{{.metadata.name}} type={{.spec.type}} cluster-ip={{.spec.clusterIP}} ports={{range .spec.ports}}{{.name}}:{{.port}} {{end}}{{"\n"}}{{end}}', 'services', '--selector=app.kubernetes.io/name=keycloak')
    Invoke-TkShow @('Ready pod addresses', 'tpl', '{{range .items}}{{range .endpoints}}{{if .conditions.ready}}{{range .addresses}}{{.}} {{end}}{{end}}{{end}}{{end}}', 'endpointslices.discovery.k8s.io', '--selector=kubernetes.io/service-name=keycloak')
    Invoke-TkField @('In-cluster address', "http://keycloak.$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):8080")
    Invoke-TkField @('Public address', "https://$(Get-TkVal 'CFG.KEYCLOAK_HOST')")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
