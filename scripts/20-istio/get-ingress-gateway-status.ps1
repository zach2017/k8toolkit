# =============================================================================
# get-ingress-gateway-status.ps1 - Show the ingress gateway pods, Service address, ports and the Gateway resources bound to it.
#
# Category  : 20-istio (Istio (installation and management))
# Operation : read-only
# Help      : .\get-ingress-gateway-status.ps1 --help   (or get-ingress-gateway-status.bat /?)
#
# Generated from registry/20-istio.yaml by tools/generate.py.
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
  get-ingress-gateway-status  (version 1.0.0, category 20-istio)

PURPOSE
  Show the ingress gateway pods, Service address, ports and the Gateway
  resources bound to it.

SIMPLE EXPLANATION
  Istio is like the internal traffic and security system of the store: it
  guides every trolley and checks every badge between departments. This
  script reads the current Istio components and shows them, so you can see
  what exists and how it is doing.

WHEN TO USE
  - You want to see the current Istio components.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-ingress-gateway-status.sh [OPTIONS]
  Windows       get-ingress-gateway-status.bat [OPTIONS]
  PowerShell    .\get-ingress-gateway-status.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./get-ingress-gateway-status.sh
    ./get-ingress-gateway-status.sh --output json
  Windows
    get-ingress-gateway-status.bat
    get-ingress-gateway-status.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pods --namespace=<istio_gateway_namespace> --selector=<istio_gateway_selector> -o
  go-template=<fields>
  kubectl get services --namespace=<istio_gateway_namespace> --selector=<istio_gateway_selector> -o
  go-template=<fields>
  kubectl get gateways.networking.istio.io --all-namespaces -o go-template=<fields>
  kubectl get secrets --namespace=<istio_gateway_namespace> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list pods
  get, list services
  get, list gateways
  get, list secrets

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
  verify-istio-gateway, get-ingress-gateway-logs,
  port-forward-ingress-gateway, get-istio-gateways, check-gateway-routes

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
  docs/15-Istio-Installation.md
  https://istio.io/latest/docs/setup/install/helm/
  https://istio.io/latest/docs/setup/upgrade/helm/
  https://istio.io/latest/docs/releases/supported-releases/
  https://learn.microsoft.com/azure/aks/istio-about
============================================================
'@
Initialize-Tk @{ Name = 'get-ingress-gateway-status'; Purpose = 'Show the ingress gateway pods, Service address, ports and the Gateway resources bound to it.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_pod_states = (@'
{{range .items}}{{.metadata.name}}: {{.status.phase}}{{range .status.containerStatuses}} [{{.name}} ready={{.ready}} restarts={{.restartCount}}{{if .state.waiting}} waiting={{.state.waiting.reason}}{{end}}{{if .state.terminated}} terminated={{.state.terminated.reason}}{{end}}]{{end}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkLreport @('Ingress gateway status')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')")
    Invoke-TkShow @('Pods', 'tpl', $Tpl_pod_states, 'pods', "--namespace=$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')", "--selector=$(Get-TkVal 'CFG.ISTIO_GATEWAY_SELECTOR')")
    Invoke-TkShow @('Service', 'ctpl', '{{range .items}}{{.metadata.name}} type={{.spec.type}} cluster-ip={{.spec.clusterIP}} external={{range .status.loadBalancer.ingress}}{{.ip}}{{.hostname}} {{end}}{{"\n"}}{{range .spec.ports}}  port {{.name}}: {{.port}} -> {{.targetPort}}{{with .nodePort}} (node port {{.}}){{end}}{{"\n"}}{{end}}{{end}}', 'services', "--namespace=$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')", "--selector=$(Get-TkVal 'CFG.ISTIO_GATEWAY_SELECTOR')")
    Invoke-TkShow @('Gateway resources (namespace/name: hosts)', 'ctpl', '{{range .items}}{{.metadata.namespace}}/{{.metadata.name}}: {{range .spec.servers}}{{.port.number}}/{{.port.protocol}} {{range .hosts}}{{.}} {{end}}{{end}}{{"\n"}}{{end}}', 'gateways.networking.istio.io', '--all-namespaces')
    Invoke-TkShow @('TLS Secrets in the gateway namespace', 'ctpl', '{{range .items}}{{if eq .type "kubernetes.io/tls"}}{{.metadata.name}} {{end}}{{end}}', 'secrets', "--namespace=$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
