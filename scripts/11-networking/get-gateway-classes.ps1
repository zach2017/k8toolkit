# =============================================================================
# get-gateway-classes.ps1 - List Gateway API GatewayClasses and whether their controller accepted them.
#
# Category  : 11-networking (Networking and Connectivity)
# Operation : read-only
# Help      : .\get-gateway-classes.ps1 --help   (or get-gateway-classes.bat /?)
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
  get-gateway-classes  (version 1.0.0, category 11-networking)

PURPOSE
  List Gateway API GatewayClasses and whether their controller accepted
  them.

SIMPLE EXPLANATION
  The Istio gateway is like the main entrance with a security desk: every
  visitor comes in here and is sent to the right department. This script
  reads the current Istio gateways and shows them, so you can see what
  exists and how it is doing.

WHEN TO USE
  - You want to see the current Istio gateways.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-gateway-classes.sh [OPTIONS]
  Windows       get-gateway-classes.bat [OPTIONS]
  PowerShell    .\get-gateway-classes.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --selector VALUE      Label selector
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
    ./get-gateway-classes.sh
    ./get-gateway-classes.sh --output json
  Windows
    get-gateway-classes.bat
    get-gateway-classes.bat --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl get crd gatewayclasses.gateway.networking.k8s.io -o name
  kubectl get gatewayclasses.gateway.networking.k8s.io [--selector=<selector>] -o
  go-template=<columns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Istio creates the GatewayClass 'istio' automatically when the Gateway API
  CRDs are installed.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list crd
  get, list gatewayclasses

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
  get-gateways, get-http-routes, install-gateway-api-crds,
  get-ingress-classes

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
Initialize-Tk @{ Name = 'get-gateway-classes'; Purpose = 'List Gateway API GatewayClasses and whether their controller accepted them.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'selector' 'value' '' 'selector' 0 'Label selector'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html,native' 0 'Output format: table, text, json, yaml, csv, markdown, html, native (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_rows = (@'
{{range .items}}{{.metadata.name}}{{"\t"}}{{.spec.controllerName}}{{"\t"}}{{range .status.conditions}}{{if eq .type "Accepted"}}{{.status}}{{end}}{{end}}{{"\t"}}{{.metadata.creationTimestamp}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    if (-not (Test-TkOk @('k', 'get', 'crd', 'gatewayclasses.gateway.networking.k8s.io', '-o', 'name'))) {
        Invoke-TkFail @('6', 'The Gateway API is not installed in this cluster (the GatewayClass CRD is missing). See install-gateway-api-crds.')
    }
    $a = @('NAME,CONTROLLER,ACCEPTED,AGE:age', $Tpl_rows, 'gatewayclasses.gateway.networking.k8s.io')
    if ($Opt['selector']) { $a += "--selector=$($Opt['selector'])" }
    Invoke-TkClist $a
}

Start-Tk { Invoke-Main }
