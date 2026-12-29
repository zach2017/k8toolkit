# =============================================================================
# get-gateways.ps1 - List Gateway API Gateways with class, addresses, listeners and status.
#
# Category  : 11-networking (Networking and Connectivity)
# Operation : read-only
# Help      : .\get-gateways.ps1 --help   (or get-gateways.bat /?)
#
# Generated from registry/11-networking.yaml by tools/generate.py.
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
  get-gateways  (version 1.0.0, category 11-networking)

PURPOSE
  List Gateway API Gateways with class, addresses, listeners and status.

SIMPLE EXPLANATION
  The Istio gateway is like the main entrance with a security desk: every
  visitor comes in here and is sent to the right department. This script
  reads the current Istio gateways and shows them, so you can see what
  exists and how it is doing.

WHEN TO USE
  - You want to see the current Istio gateways.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-gateways.sh [OPTIONS]
  Windows       get-gateways.bat [OPTIONS]
  PowerShell    .\get-gateways.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --selector VALUE      Label selector
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --all-namespaces      Search every namespace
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
    ./get-gateways.sh --namespace demo
    ./get-gateways.sh --all-namespaces --output json
  Windows
    get-gateways.bat --namespace demo
    get-gateways.bat --all-namespaces --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl get crd gateways.gateway.networking.k8s.io -o name
  kubectl get gateways.gateway.networking.k8s.io [--selector=<selector>] -o go-template=<columns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  These are Kubernetes Gateway API objects (gateway.networking.k8s.io).
  Istio's own Gateway kind (networking.istio.io) is listed by
  get-istio-gateways.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list crd
  get, list gateways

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
  get-http-routes, get-gateway-classes, get-istio-gateways,
  check-gateway-routes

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
  https://kubernetes.io/docs/concepts/services-networking/
  https://kubernetes.io/docs/concepts/services-networking/network-policies/
  https://gateway-api.sigs.k8s.io/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-service/
============================================================
'@
Initialize-Tk @{ Name = 'get-gateways'; Purpose = 'List Gateway API Gateways with class, addresses, listeners and status.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'selector' 'value' '' 'selector' 0 'Label selector'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'all-namespaces' 'flag' '' '' 0 'Search every namespace'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html,native' 0 'Output format: table, text, json, yaml, csv, markdown, html, native (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_rows = (@'
{{range .items}}{{.metadata.namespace}}{{"\t"}}{{.metadata.name}}{{"\t"}}{{.spec.gatewayClassName}}{{"\t"}}{{range .status.addresses}}{{.value}} {{end}}{{"\t"}}{{range .status.conditions}}{{if eq .type "Programmed"}}{{.status}}{{end}}{{end}}{{"\t"}}{{range .spec.listeners}}{{.name}}:{{.port}}/{{.protocol}} {{end}}{{"\t"}}{{.metadata.creationTimestamp}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    if (-not (Test-TkOk @('k', 'get', 'crd', 'gateways.gateway.networking.k8s.io', '-o', 'name'))) {
        Invoke-TkFail @('6', 'The Gateway API is not installed in this cluster (the Gateway CRD is missing). For Istio''s own Gateway objects use get-istio-gateways.')
    }
    $a = @('NAMESPACE,NAME,CLASS,ADDRESS,PROGRAMMED,LISTENERS,AGE:age', $Tpl_rows, 'gateways.gateway.networking.k8s.io')
    if ($Opt['selector']) { $a += "--selector=$($Opt['selector'])" }
    Invoke-TkList $a
}

Start-Tk { Invoke-Main }
