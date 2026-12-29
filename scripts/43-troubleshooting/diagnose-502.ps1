# =============================================================================
# diagnose-502.ps1 - Diagnose an HTTP 502 (Bad Gateway) answer - the proxy reached the backend but got garbage or a broken connection.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-502.ps1 --help   (or diagnose-502.bat /?)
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
  diagnose-502  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose an HTTP 502 (Bad Gateway) answer - the proxy reached the backend
  but got garbage or a broken connection.

SIMPLE EXPLANATION
  An HTTP status code is the short note a receptionist hands back. This
  script reads the building's rules to find out who wrote the note and why.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-502.sh [OPTIONS]
  Windows       diagnose-502.bat [OPTIONS]
  PowerShell    .\diagnose-502.ps1 [OPTIONS]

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
    ./diagnose-502.sh --namespace demo
    ./diagnose-502.sh --namespace demo --output markdown
  Windows
    diagnose-502.bat --namespace demo
    diagnose-502.bat --namespace demo --output markdown

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get services -o go-template=<fields>
  kubectl get pods -o go-template=<fields>
  kubectl get destinationrules.networking.istio.io -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A 502 means the connection to the application was made, but the answer was
  not valid HTTP or the connection broke mid-request.
  Usual causes: a port named http- that actually speaks HTTPS or gRPC (or
  the other way round) - the proxy then cannot parse the answer; the
  application closing idle connections sooner than the proxy expects; a pod
  dying mid-request. In the sidecar log look at the response flags: UPE
  (upstream protocol error), UC (upstream connection terminated).
  The script reads configuration and state; it sends no request. To
  reproduce the answer use test-gateway-route or check-http-endpoint.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list services
  get, list pods
  get, list destinationrules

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
  get-istio-proxy-logs, diagnose-service, get-pod-logs, diagnose-network,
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
Initialize-Tk @{ Name = 'diagnose-502'; Purpose = 'Diagnose an HTTP 502 (Bad Gateway) answer - the proxy reached the backend but got garbage or a broken connection.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_restarts = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{if gt .restartCount 3}}{{$n}}/{{.name}}: {{.restartCount}} restarts{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_oom = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{$c := .name}}{{$r := .restartCount}}{{with .lastState.terminated}}{{if eq .reason "OOMKilled"}}{{$n}}/{{$c}}: killed at {{.finishedAt}} (restarts: {{$r}}){{"\n"}}{{end}}{{end}}{{with .state.terminated}}{{if eq .reason "OOMKilled"}}{{$n}}/{{$c}}: killed at {{.finishedAt}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('HTTP 502 diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkInfoline @('A 502 means the connection to the application was made, but the answer was not valid HTTP or the connection broke mid-request.')
    Invoke-TkEvidence @('Service ports (name: port -> targetPort, protocol hint)', 'tpl', '{{range .items}}{{$s := .metadata.name}}{{range .spec.ports}}{{$s}}: {{.name}} {{.port}} -> {{.targetPort}}{{with .appProtocol}} ({{.}}){{end}}{{"\n"}}{{end}}{{end}}', 'services')
    Invoke-TkWcheck @('No container restarted recently', 'empty', '', '20', 'Requests in flight when a container dies end as 502 or 503.', 'diagnose-crashloop diagnose-oom', 'tpl', $Tpl_restarts, 'pods')
    Invoke-TkWcheck @('No container was killed for memory', 'empty', '', '20', 'A JVM that is killed mid-request produces 502s.', 'diagnose-oom', 'tpl', $Tpl_oom, 'pods')
    Invoke-TkEvidence @('DestinationRules that change how the proxy talks to backends (name: host, tls mode)', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{$h := .spec.host}}{{with .spec.trafficPolicy}}{{with .tls}}{{$n}}: {{$h}}, {{.mode}}{{"\n"}}{{end}}{{end}}{{end}}', 'destinationrules.networking.istio.io')
    Invoke-TkInfoline @('Next: Usual causes: a port named http- that actually speaks HTTPS or gRPC (or the other way round) - the proxy then cannot parse the answer; the application closing idle connections sooner than the proxy expects; a pod dying mid-request. In the sidecar log look at the response flags: UPE (upstream protocol error), UC (upstream connection terminated).')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
