# =============================================================================
# diagnose-istio.ps1 - Diagnose the service mesh - control plane, injection, gateways, and whether the proxies have current configuration.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-istio.ps1 --help   (or diagnose-istio.bat /?)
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
  diagnose-istio  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose the service mesh - control plane, injection, gateways, and
  whether the proxies have current configuration.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-istio.sh [OPTIONS]
  Windows       diagnose-istio.bat [OPTIONS]
  PowerShell    .\diagnose-istio.ps1 [OPTIONS]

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
    ./diagnose-istio.sh
    ./diagnose-istio.sh --output markdown
  Windows
    diagnose-istio.bat
    diagnose-istio.bat --output markdown

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployments --all-namespaces --selector=app=istiod -o go-template=<fields>
  kubectl get mutatingwebhookconfigurations --selector=app=sidecar-injector -o name
  kubectl get pods --namespace=<istio_gateway_namespace> -o go-template=<fields>
  kubectl get events --namespace=<istio_namespace> --field-selector=type=Warning
  --sort-by=.lastTimestamp -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The two istioctl lines show UNKNOWN when istioctl is not installed on this
  computer; everything else works without it.
  On AKS with the Istio add-on the control plane is managed by Azure: read
  it, do not repair it by hand (get-aks-istio-status).

REQUIRED DEPENDENCIES
  kubectl
  Optional: istioctl.

REQUIRED PERMISSIONS
  get, list deployments
  get, list mutatingwebhookconfigurations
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
  get-istio-status, get-istio-errors, analyze-istio, diagnose-istio-gateway,
  diagnose-sidecar, diagnose-mtls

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
Initialize-Tk @{ Name = 'diagnose-istio'; Purpose = 'Diagnose the service mesh - control plane, injection, gateways, and whether the proxies have current configuration.'; Deps = 'kubectl' } $TkHelp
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

$Tpl_warn_events = (@'
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkLreport @('Istio diagnostic report')
    Invoke-TkShow @('Installation', 'fn', 'tk_component_state', 'istio')
    Invoke-TkCheck @('istiod has ready replicas', 'match', '^[1-9]', '15', 'No istiod replica is ready: proxies keep their last configuration, new pods get no sidecar, certificates are not renewed.', 'verify-istiod get-istio-errors', 'ctpl', '{{range .items}}{{or .status.readyReplicas 0}}{{"\n"}}{{end}}', 'deployments', '--all-namespaces', '--selector=app=istiod')
    Invoke-TkCheck @('The sidecar injector is registered', 'nonempty', '', '15', 'No sidecar-injector webhook: new pods are created without sidecars.', 'check-sidecar-injection verify-istiod', 'k', 'get', 'mutatingwebhookconfigurations', '--selector=app=sidecar-injector', '-o', 'name')
    Invoke-TkCheck @('Every ingress gateway pod is ready', 'empty', '', '15', 'Gateway pods that are not ready: nothing from outside reaches the mesh.', 'diagnose-istio-gateway get-ingress-gateway-logs', 'ctpl', $Tpl_not_ready_pods, 'pods', "--namespace=$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')")
    Invoke-TkWcheck @('Every proxy has current configuration', 'nomatch', 'STALE|NOT SENT', '20', 'Proxies that did not accept the latest configuration (STALE), or were never sent one.', 'get-istio-proxy-status get-istio-errors', 'fn', 'tk_ic', 'proxy-status')
    Invoke-TkWcheck @('Istio''s own analysis finds no errors', 'nomatch', 'Error \[', '20', 'istioctl analyze reports configuration errors.', 'analyze-istio', 'fn', 'tk_ic', 'analyze', '--all-namespaces')
    Invoke-TkWcheck @('No recent warning events in the Istio namespace', 'empty', '', '20', 'Warnings about the control plane.', 'get-istio-errors', 'last', '8', 'ctpl', $Tpl_warn_events, 'events', "--namespace=$(Get-TkVal 'CFG.ISTIO_NAMESPACE')", '--field-selector=type=Warning', '--sort-by=.lastTimestamp')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
