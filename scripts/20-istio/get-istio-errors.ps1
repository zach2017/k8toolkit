# =============================================================================
# get-istio-errors.ps1 - Collect the signs of trouble in the mesh - unready components, warning events and known errors in the istiod log.
#
# Category  : 20-istio (Istio (installation and management))
# Operation : read-only
# Help      : .\get-istio-errors.ps1 --help   (or get-istio-errors.bat /?)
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
  get-istio-errors  (version 1.0.0, category 20-istio)

PURPOSE
  Collect the signs of trouble in the mesh - unready components, warning
  events and known errors in the istiod log.

SIMPLE EXPLANATION
  Istio is like the internal traffic and security system of the store: it
  guides every trolley and checks every badge between departments. This
  script reads the current Istio components and shows them, so you can see
  what exists and how it is doing.

WHEN TO USE
  - You want to see the current Istio components.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-istio-errors.sh [OPTIONS]
  Windows       get-istio-errors.bat [OPTIONS]
  PowerShell    .\get-istio-errors.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --since VALUE         How far back to look [default: 30m]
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
    ./get-istio-errors.sh
    ./get-istio-errors.sh --output json
  Windows
    get-istio-errors.bat
    get-istio-errors.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployments --all-namespaces --selector=app=istiod -o go-template=<fields>
  kubectl get pods --namespace=<istio_gateway_namespace> --selector=<istio_gateway_selector> -o
  go-template=<fields>
  kubectl get events --namespace=<istio_namespace> -o go-template=<fields>
  kubectl get events --namespace=<istio_gateway_namespace> -o go-template=<fields>
  kubectl logs --namespace=<istio_namespace> --selector=app=istiod --since=<since> --tail=2000
  --prefix
  kubectl logs --namespace=<istio_gateway_namespace> --selector=<istio_gateway_selector>
  --since=<since> --tail=2000

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Possible causes are listed as possibilities; a confirmed error is
  something the cluster itself reported.
  For one request that failed, the fastest route is the gateway access log:
  get-ingress-gateway-logs --search ' 503 '.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list deployments
  get, list pods
  get, list events
  get pods/log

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
  get-istio-status, analyze-istio, summarize-errors, diagnose-503,
  get-ingress-gateway-logs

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
Initialize-Tk @{ Name = 'get-istio-errors'; Purpose = 'Collect the signs of trouble in the mesh - unready components, warning events and known errors in the istiod log.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'since' 'value' '30m' 'duration' 0 'How far back to look'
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
    Invoke-TkLreport @('Istio errors')
    Invoke-TkField @('Period', "last $($Opt['since'])")
    Invoke-TkSection @('Components')
    Invoke-TkCheck @('istiod replicas are ready', 'empty', '', '15', 'Some istiod replicas are not ready.', 'verify-istiod', 'ctpl', '{{range .items}}{{if ne .status.readyReplicas .spec.replicas}}{{.metadata.namespace}}/{{.metadata.name}} {{.status.readyReplicas}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}', 'deployments', '--all-namespaces', '--selector=app=istiod')
    Invoke-TkWcheck @('Gateway pods are ready', 'empty', '', '15', 'Some gateway pods are not ready.', 'verify-istio-gateway', 'tpl', $Tpl_not_ready_pods, 'pods', "--namespace=$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')", "--selector=$(Get-TkVal 'CFG.ISTIO_GATEWAY_SELECTOR')")
    Invoke-TkSection @('Events')
    Invoke-TkWcheck @("No warning events in $(Get-TkVal 'CFG.ISTIO_NAMESPACE')", 'empty', '', '20', 'Warning events found.', 'get-namespace-events', 'tpl', $Tpl_warn_events, 'events', "--namespace=$(Get-TkVal 'CFG.ISTIO_NAMESPACE')")
    Invoke-TkWcheck @("No warning events in $(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')", 'empty', '', '20', 'Warning events found.', 'get-namespace-events', 'tpl', $Tpl_warn_events, 'events', "--namespace=$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')")
    Invoke-TkSection @('istiod log')
    Invoke-TkWcheck @('No error lines in the istiod log', 'empty', '', '20', 'The control plane logged errors.', 'get-pod-logs summarize-errors', 'last', '15', 'grep', '(^|[^a-z])(error|fatal|panic)', 'k', 'logs', "--namespace=$(Get-TkVal 'CFG.ISTIO_NAMESPACE')", '--selector=app=istiod', "--since=$($Opt['since'])", '--tail=2000', '--prefix')
    Invoke-TkSection @('Known problems in the gateway log')
    Invoke-TkCatalog @('k', 'logs', "--namespace=$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')", "--selector=$(Get-TkVal 'CFG.ISTIO_GATEWAY_SELECTOR')", "--since=$($Opt['since'])", '--tail=2000')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
