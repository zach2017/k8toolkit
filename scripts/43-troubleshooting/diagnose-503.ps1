# =============================================================================
# diagnose-503.ps1 - Diagnose an HTTP 503 (Service Unavailable) answer - no healthy backend could be reached.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-503.ps1 --help   (or diagnose-503.bat /?)
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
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
  diagnose-503  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose an HTTP 503 (Service Unavailable) answer - no healthy backend
  could be reached.

SIMPLE EXPLANATION
  An HTTP status code is the short note a receptionist hands back. This
  script reads the building's rules to find out who wrote the note and why.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-503.sh [OPTIONS]
  Windows       diagnose-503.bat [OPTIONS]
  PowerShell    .\diagnose-503.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./diagnose-503.sh --namespace demo
    ./diagnose-503.sh --namespace demo --output markdown
  Windows
    diagnose-503.bat --namespace demo
    diagnose-503.bat --namespace demo --output markdown

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployments -o go-template=<fields>
  kubectl get destinationrules.networking.istio.io -o go-template=<fields>
  kubectl get pods -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A 503 from the mesh means the proxy had nobody to send the request to, or
  the connection to the backend failed.
  The sidecar log's response flags name the reason: UH no healthy upstream
  (no ready pod, or a subset without pods); UF upstream connection failure
  (wrong port, mutual TLS mismatch); UO overflow (a circuit breaker limit);
  NR no route. get-istio-proxy-logs --search ' 503 ' on the CALLING pod or
  the gateway shows them.
  The script reads configuration and state; it sends no request. To
  reproduce the answer use test-gateway-route or check-http-endpoint.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list deployments
  get, list destinationrules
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
  get-istio-proxy-logs, diagnose-service, diagnose-mtls, diagnose-network,
  diagnose-service, diagnose-istio-gateway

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
  docs/33-Troubleshooting.md
  https://kubernetes.io/docs/tasks/debug/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/
  https://istio.io/latest/docs/ops/common-problems/
  https://keda.sh/docs/latest/troubleshooting/
============================================================
'@
Initialize-Tk @{ Name = 'diagnose-503'; Purpose = 'Diagnose an HTTP 503 (Service Unavailable) answer - no healthy backend could be reached.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_deploy_not_ready = (@'
{{range .items}}{{if ne (or .status.readyReplicas 0) (or .spec.replicas 0)}}{{.metadata.name}} {{or .status.readyReplicas 0}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_no_sidecar = (@'
{{range .items}}{{if eq .status.phase "Running"}}{{$n := .metadata.name}}{{$has := false}}{{range .spec.containers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{range .spec.initContainers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{if not $has}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('HTTP 503 diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkInfoline @('A 503 from the mesh means the proxy had nobody to send the request to, or the connection to the backend failed.')
    Invoke-TkCheck @('Every Deployment in the namespace has ready replicas', 'empty', '', '15', 'No ready pod - the most common reason for a 503.', 'diagnose-deployment diagnose-probe-failure', 'tpl', $Tpl_deploy_not_ready, 'deployments')
    Invoke-TkCheck @('Every route points at a Service with ready endpoints', 'empty', '', '15', 'Routes to a Service that does not exist, or whose pods are not ready.', 'check-gateway-backends diagnose-service', 'fn', 'tk_route_backend_problems')
    Invoke-TkCheck @('No DestinationRule conflicts with mutual TLS', 'empty', '', '8', 'A DestinationRule tells clients to use plain text or one-way TLS while the server requires mutual TLS: the connection is reset and the client''s proxy answers 503.', 'diagnose-mtls get-destination-rule-tls', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{$h := .spec.host}}{{with .spec.trafficPolicy}}{{with .tls}}{{if or (eq .mode "DISABLE") (eq .mode "SIMPLE")}}{{$n}}: host {{$h}}, mode {{.mode}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}', 'destinationrules.networking.istio.io')
    Invoke-TkEvidence @('DestinationRule subsets (rule: host, subset -> labels). A subset without matching pods answers 503.', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{$h := .spec.host}}{{range .spec.subsets}}{{$n}}: {{$h}}, {{.name}} -> {{range $k, $v := .labels}}{{$k}}={{$v}} {{end}}{{"\n"}}{{end}}{{end}}', 'destinationrules.networking.istio.io')
    Invoke-TkEvidence @('Circuit breakers (rule: host, max connections, pending requests, ejection after errors)', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{$h := .spec.host}}{{with .spec.trafficPolicy}}{{if or .connectionPool .outlierDetection}}{{$n}}: {{$h}}{{with .connectionPool}}{{with .tcp}}, maxConnections {{.maxConnections}}{{end}}{{with .http}}, http1MaxPendingRequests {{.http1MaxPendingRequests}}{{end}}{{end}}{{with .outlierDetection}}, eject after {{.consecutive5xxErrors}} errors{{end}}{{"\n"}}{{end}}{{end}}{{end}}', 'destinationrules.networking.istio.io')
    Invoke-TkShow @('Mutual TLS mode', 'fn', 'tk_mtls_effective', "$(Get-TkVal 'NS')")
    Invoke-TkWcheck @('Every pod has a sidecar', 'empty', '', '20', 'Under STRICT mutual TLS a pod without a sidecar cannot be called from the mesh.', 'verify-sidecars', 'tpl', $Tpl_no_sidecar, 'pods')
    Invoke-TkInfoline @('Next: The sidecar log''s response flags name the reason: UH no healthy upstream (no ready pod, or a subset without pods); UF upstream connection failure (wrong port, mutual TLS mismatch); UO overflow (a circuit breaker limit); NR no route. get-istio-proxy-logs --search '' 503 '' on the CALLING pod or the gateway shows them.')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
