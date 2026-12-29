# =============================================================================
# diagnose-404.ps1 - Diagnose an HTTP 404 (Not Found) answer.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-404.ps1 --help   (or diagnose-404.bat /?)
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
  diagnose-404  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose an HTTP 404 (Not Found) answer.

SIMPLE EXPLANATION
  An HTTP status code is the short note a receptionist hands back. This
  script reads the building's rules to find out who wrote the note and why.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-404.sh [OPTIONS]
  Windows       diagnose-404.bat [OPTIONS]
  PowerShell    .\diagnose-404.ps1 [OPTIONS]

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
    ./diagnose-404.sh --namespace demo
    ./diagnose-404.sh --namespace demo --output markdown
  Windows
    diagnose-404.bat --namespace demo
    diagnose-404.bat --namespace demo --output markdown

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get virtualservices.networking.istio.io --all-namespaces -o go-template=<fields>
  kubectl get gateways.networking.istio.io --all-namespaces -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A 404 with the header 'server: istio-envoy' and an empty body comes from
  the gateway: no route matched the host and path. A 404 with a JSON body
  ('Not Found', a timestamp, a path) comes from the application.
  Check the Host header first: a request to the gateway's IP address without
  the right host name matches no route. Use the name (hosts file) or curl
  --resolve. Paths are matched exactly as written: /api and /api/ differ,
  and a rewrite can change what the application receives.
  The script reads configuration and state; it sends no request. To
  reproduce the answer use test-gateway-route or check-http-endpoint.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list virtualservices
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
  test-gateway-route, check-gateway-routes, get-ingress-gateway-logs,
  diagnose-network, diagnose-service, diagnose-istio-gateway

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
Initialize-Tk @{ Name = 'diagnose-404'; Purpose = 'Diagnose an HTTP 404 (Not Found) answer.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('HTTP 404 diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkInfoline @('A 404 with the header ''server: istio-envoy'' and an empty body comes from the gateway: no route matched the host and path. A 404 with a JSON body (''Not Found'', a timestamp, a path) comes from the application.')
    Invoke-TkEvidence @('Routes (VirtualService: hosts | gateways)', 'ctpl', '{{range .items}}{{.metadata.namespace}}/{{.metadata.name}}: {{range .spec.hosts}}{{.}} {{end}}| {{range .spec.gateways}}{{.}} {{end}}{{"\n"}}{{end}}', 'virtualservices.networking.istio.io', '--all-namespaces')
    Invoke-TkCheck @('Every route is attached to a Gateway that serves its host', 'empty', '', '8', 'These routes are ignored by the gateway, so their hosts answer 404.', 'check-gateway-routes install-gateway-config', 'fn', 'tk_route_gateway_problems')
    Invoke-TkCheck @('No host is claimed twice', 'empty', '', '17', 'With two VirtualServices for one host, one of them may win and the other''s paths answer 404.', 'check-route-conflicts', 'fn', 'tk_route_conflicts')
    Invoke-TkEvidence @('Hosts that the Gateways serve', 'ctpl', '{{range .items}}{{$n := printf "%s/%s" .metadata.namespace .metadata.name}}{{range .spec.servers}}{{$n}}: {{range .hosts}}{{.}} {{end}}port {{.port.number}}{{"\n"}}{{end}}{{end}}', 'gateways.networking.istio.io', '--all-namespaces')
    Invoke-TkInfoline @('Next: Check the Host header first: a request to the gateway''s IP address without the right host name matches no route. Use the name (hosts file) or curl --resolve. Paths are matched exactly as written: /api and /api/ differ, and a rewrite can change what the application receives.')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
