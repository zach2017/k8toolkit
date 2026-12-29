# =============================================================================
# get-istio-status.ps1 - Show a one-page health summary of the mesh - control plane, gateways, CRDs, injection and proxies.
#
# Category  : 20-istio (Istio (installation and management))
# Operation : read-only
# Help      : .\get-istio-status.ps1 --help   (or get-istio-status.bat /?)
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
  get-istio-status  (version 1.0.0, category 20-istio)

PURPOSE
  Show a one-page health summary of the mesh - control plane, gateways,
  CRDs, injection and proxies.

SIMPLE EXPLANATION
  Istio is like the internal traffic and security system of the store: it
  guides every trolley and checks every badge between departments. This
  script reads the current Istio components and shows them, so you can see
  what exists and how it is doing.

WHEN TO USE
  - You want to see the current Istio components.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-istio-status.sh [OPTIONS]
  Windows       get-istio-status.bat [OPTIONS]
  PowerShell    .\get-istio-status.ps1 [OPTIONS]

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
    ./get-istio-status.sh
    ./get-istio-status.sh --output json
  Windows
    get-istio-status.bat
    get-istio-status.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployments --all-namespaces --selector=app=istiod -o go-template=<fields>
  kubectl get deployments --all-namespaces --selector=app=istiod -o name
  kubectl get pods --namespace=<istio_gateway_namespace> --selector=<istio_gateway_selector> -o
  go-template=<fields>
  kubectl get events --namespace=<istio_namespace> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list deployments
  get, list pods
  get, list events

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
  detect-istio-installation, verify-istiod, verify-istio-gateway,
  get-istio-proxies, get-istio-errors, analyze-istio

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
Initialize-Tk @{ Name = 'get-istio-status'; Purpose = 'Show a one-page health summary of the mesh - control plane, gateways, CRDs, injection and proxies.'; Deps = 'kubectl' } $TkHelp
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
    Invoke-TkLreport @('Istio status')
    Invoke-TkShow @('Installation', 'fn', 'tk_component_state', 'istio')
    Invoke-TkSection @('Control plane')
    Invoke-TkCheck @('istiod replicas are ready', 'empty', '', '15', 'Some istiod replicas are not ready.', 'verify-istiod get-pod-logs', 'ctpl', '{{range .items}}{{if ne .status.readyReplicas .spec.replicas}}{{.metadata.namespace}}/{{.metadata.name}} {{.status.readyReplicas}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}', 'deployments', '--all-namespaces', '--selector=app=istiod')
    Invoke-TkCheck @('At least one istiod exists', 'nonempty', '', '6', 'No istiod Deployment in the cluster.', 'detect-istio-installation install-istiod', 'k', 'get', 'deployments', '--all-namespaces', '--selector=app=istiod', '-o', 'name')
    Invoke-TkSection @('Ingress gateway')
    Invoke-TkWcheck @('Gateway pods are ready', 'empty', '', '15', 'Some gateway pods are not ready.', 'verify-istio-gateway', 'tpl', $Tpl_not_ready_pods, 'pods', "--namespace=$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')", "--selector=$(Get-TkVal 'CFG.ISTIO_GATEWAY_SELECTOR')")
    Invoke-TkSection @('Mesh')
    Invoke-TkStat @('Istio CRDs', 'istioCrds', 'count', 'grep', 'istio\.io', 'k', 'get', 'customresourcedefinitions', '-o', 'name')
    Invoke-TkStat @('Namespaces with sidecar injection', 'injectedNamespaces', 'count', 'ctpl', '{{range .items}}{{if or (eq (index .metadata.labels "istio-injection") "enabled") (index .metadata.labels "istio.io/rev")}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}', 'namespaces')
    Invoke-TkStat @('Pods with a sidecar', 'proxies', 'count', 'ctpl', '{{range $p := .items}}{{range .spec.containers}}{{if eq .name "istio-proxy"}}{{$p.metadata.name}}{{"\n"}}{{end}}{{end}}{{range .spec.initContainers}}{{if eq .name "istio-proxy"}}{{$p.metadata.name}}{{"\n"}}{{end}}{{end}}{{end}}', 'pods', '--all-namespaces')
    Invoke-TkWcheck @("No warning events in $(Get-TkVal 'CFG.ISTIO_NAMESPACE')", 'empty', '', '20', 'There are warning events in the control plane namespace.', 'get-namespace-events get-istio-errors', 'tpl', $Tpl_warn_events, 'events', "--namespace=$(Get-TkVal 'CFG.ISTIO_NAMESPACE')")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
