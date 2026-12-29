# =============================================================================
# get-service-endpoints.ps1 - List the pod addresses behind Services and whether each one is ready.
#
# Category  : 10-services (Services)
# Operation : read-only
# Help      : .\get-service-endpoints.ps1 --help   (or get-service-endpoints.bat /?)
#
# Generated from registry/10-services.yaml by tools/generate.py.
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
  get-service-endpoints  (version 1.0.0, category 10-services)

PURPOSE
  List the pod addresses behind Services and whether each one is ready.

SIMPLE EXPLANATION
  A Service is the name of a counter ('bakery'); the endpoints are the staff
  members actually standing behind it right now. If the list is empty,
  customers walk up to an unstaffed counter. READY=true means that staff
  member is able to serve.

WHEN TO USE
  - You want to see the current services.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-service-endpoints.sh [OPTIONS]
  Windows       get-service-endpoints.bat [OPTIONS]
  PowerShell    .\get-service-endpoints.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --service VALUE       Only the endpoints of this Service
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --all-namespaces      Search every namespace
  --watch               Refresh until stopped with Ctrl+C or --timeout
  --interval VALUE      Seconds between refreshes [default: 5]
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, text, json, yaml, csv,
                        markdown, html, native (default: profile value, else
                        table)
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
    ./get-service-endpoints.sh --namespace demo
    ./get-service-endpoints.sh --namespace demo --output json
  Windows
    get-service-endpoints.bat --namespace demo
    get-service-endpoints.bat --namespace demo --output json

EXPECTED OUTPUT
  One row per pod address behind each Service. 'No resources found' means
  the Service has no endpoints at all.

WHAT IT RUNS
  kubectl get endpointslices [--selector=kubernetes.io/service-name=<service>] -o
  go-template=<columns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Endpoints come from EndpointSlices (discovery.k8s.io/v1). The older
  Endpoints API is deprecated.
  READY=false addresses receive no traffic.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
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
  get-endpoint-slices, get-service-status, get-service-selectors,
  diagnose-service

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
  docs/02-Kubernetes-Basics.md
  https://kubernetes.io/docs/concepts/services-networking/service/
  https://kubernetes.io/docs/concepts/services-networking/endpoint-slices/
  https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/
============================================================
'@
Initialize-Tk @{ Name = 'get-service-endpoints'; Purpose = 'List the pod addresses behind Services and whether each one is ready.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'service' 'value' '' 'k8sname' 0 'Only the endpoints of this Service'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'all-namespaces' 'flag' '' '' 0 'Search every namespace'
Add-TkArg 'watch' 'flag' '' '' 0 'Refresh until stopped with Ctrl+C or --timeout'
Add-TkArg 'interval' 'value' '5' 'posint' 0 'Seconds between refreshes'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html,native' 0 'Output format: table, text, json, yaml, csv, markdown, html, native (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_rows = (@'
{{range $p := .items}}{{range .endpoints}}{{$p.metadata.namespace}}{{"\t"}}{{index $p.metadata.labels "kubernetes.io/service-name"}}{{"\t"}}{{range .addresses}}{{.}} {{end}}{{"\t"}}{{.conditions.ready}}{{"\t"}}{{.conditions.serving}}{{"\t"}}{{.conditions.terminating}}{{"\t"}}{{with .targetRef}}{{.kind}}/{{.name}}{{end}}{{"\t"}}{{.nodeName}}{{"\t"}}{{.zone}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    $a = @('NAMESPACE,SERVICE,ADDRESS,READY,SERVING,TERMINATING,TARGET,NODE,ZONE', $Tpl_rows, 'endpointslices')
    if ($Opt['service']) { $a += "--selector=kubernetes.io/service-name=$($Opt['service'])" }
    Invoke-TkList $a
}

Start-Tk { Invoke-Main }
