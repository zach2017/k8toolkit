# =============================================================================
# check-route-conflicts.ps1 - Find competing routing configuration - hosts claimed by several VirtualServices, or served by both routing APIs.
#
# Category  : 21-istio-routing (Istio gateway and traffic management)
# Operation : read-only
# Help      : .\check-route-conflicts.ps1 --help   (or check-route-conflicts.bat /?)
#
# Generated from registry/21-istio-routing.yaml by tools/generate.py.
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
  check-route-conflicts  (version 1.0.0, category 21-istio-routing)

PURPOSE
  Find competing routing configuration - hosts claimed by several
  VirtualServices, or served by both routing APIs.

SIMPLE EXPLANATION
  Routing rules are like the signs above the aisles: they decide which
  department a customer is sent to. This script inspects the routing rules
  and tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-route-conflicts.sh [OPTIONS]
  Windows       check-route-conflicts.bat [OPTIONS]
  PowerShell    .\check-route-conflicts.ps1 [OPTIONS]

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
    ./check-route-conflicts.sh
  Windows
    check-route-conflicts.bat

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get httproutes.gateway.networking.k8s.io --all-namespaces -o name
  kubectl get virtualservices.networking.istio.io --all-namespaces -o name
  kubectl get virtualservices.networking.istio.io --all-namespaces -o go-template=<fields>
  kubectl get httproutes.gateway.networking.k8s.io --all-namespaces -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list httproutes
  get, list virtualservices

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
  check-gateway-routes, get-virtual-services, get-http-routes, analyze-istio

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
  docs/16-Istio-Routing.md
  https://istio.io/latest/docs/concepts/traffic-management/
  https://istio.io/latest/docs/reference/config/networking/virtual-service/
  https://istio.io/latest/docs/reference/config/networking/destination-rule/
  https://istio.io/latest/docs/tasks/traffic-management/ingress/gateway-api/
============================================================
'@
Initialize-Tk @{ Name = 'check-route-conflicts'; Purpose = 'Find competing routing configuration - hosts claimed by several VirtualServices, or served by both routing APIs.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('Route conflict check')
    Invoke-TkWcheck @('No host is claimed by more than one VirtualService', 'empty', '', '17', 'Competing VirtualServices. Merge them into one per host, or make their matches non-overlapping.', 'get-virtual-services describe-virtual-service', 'fn', 'tk_route_conflicts')
    $Opt['hr'] = Get-TkValueTry @('k', 'get', 'httproutes.gateway.networking.k8s.io', '--all-namespaces', '-o', 'name')
    $Opt['vs'] = Get-TkValueTry @('k', 'get', 'virtualservices.networking.istio.io', '--all-namespaces', '-o', 'name')
    if (($Opt['hr']) -and ($Opt['vs'])) {
        Invoke-TkWarned @('Only one routing API is in use', '17', 'Both Istio VirtualServices and Gateway API HTTPRoutes exist. That is fine for DIFFERENT hosts; the same host must be served by one API only.', 'get-virtual-services get-http-routes')
        Invoke-TkShow @('Hosts of VirtualServices', 'ctpl', '{{range .items}}{{range .spec.hosts}}{{.}} {{end}}{{end}}', 'virtualservices.networking.istio.io', '--all-namespaces')
        Invoke-TkShow @('Hostnames of HTTPRoutes', 'ctpl', '{{range .items}}{{range .spec.hostnames}}{{.}} {{end}}{{end}}', 'httproutes.gateway.networking.k8s.io', '--all-namespaces')
    } else {
        Invoke-TkInfoline @('Only one routing API is in use (or no routes exist yet).')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
