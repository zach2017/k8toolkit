# =============================================================================
# diagnose-504.ps1 - Diagnose an HTTP 504 (Gateway Timeout) answer - the backend did not answer in time.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-504.ps1 --help   (or diagnose-504.bat /?)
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
  diagnose-504  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose an HTTP 504 (Gateway Timeout) answer - the backend did not answer
  in time.

SIMPLE EXPLANATION
  An HTTP status code is the short note a receptionist hands back. This
  script reads the building's rules to find out who wrote the note and why.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-504.sh [OPTIONS]
  Windows       diagnose-504.bat [OPTIONS]
  PowerShell    .\diagnose-504.ps1 [OPTIONS]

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
    ./diagnose-504.sh --namespace demo
    ./diagnose-504.sh --namespace demo --output markdown
  Windows
    diagnose-504.bat --namespace demo
    diagnose-504.bat --namespace demo --output markdown

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get virtualservices.networking.istio.io -o go-template=<fields>
  kubectl get horizontalpodautoscalers -o go-template=<fields>
  kubectl get pods -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A 504 means a proxy waited for the application's answer and gave up.
  Find WHO gave up: the sidecar log flag UT means the upstream request timed
  out at that proxy. Then look where the time goes - latency per service in
  the 'Istio mesh' dashboard, or a trace (check-distributed-tracing). A
  chain of services needs the OUTER timeout to be the longest.
  The script reads configuration and state; it sends no request. To
  reproduce the answer use test-gateway-route or check-http-endpoint.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list virtualservices
  get, list horizontalpodautoscalers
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
  configure-request-timeout, get-pod-resource-usage, query-prometheus,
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
Initialize-Tk @{ Name = 'diagnose-504'; Purpose = 'Diagnose an HTTP 504 (Gateway Timeout) answer - the backend did not answer in time.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_unscheduled = (@'
{{range .items}}{{if eq .status.phase "Pending"}}{{$n := .metadata.name}}{{range .status.conditions}}{{if and (eq .type "PodScheduled") (eq .status "False")}}{{$n}}: {{printf "%.300s" .message}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_restarts = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{if gt .restartCount 3}}{{$n}}/{{.name}}: {{.restartCount}} restarts{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('HTTP 504 diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkInfoline @('A 504 means a proxy waited for the application''s answer and gave up.')
    Invoke-TkEvidence @('Timeouts and retries on routes (VirtualService: timeout, retries)', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{range .spec.http}}{{$n}}: timeout {{with .timeout}}{{.}}{{else}}none (Istio waits without limit){{end}}{{with .retries}}, {{.attempts}} attempts, {{.perTryTimeout}} per try{{end}}{{"\n"}}{{end}}{{end}}', 'virtualservices.networking.istio.io')
    Invoke-TkWcheck @('No autoscaler is at its maximum', 'empty', '', '20', 'The workload cannot get more replicas: requests queue up and time out.', 'diagnose-hpa update-scaled-object', 'tpl', '{{range .items}}{{if eq .status.currentReplicas .spec.maxReplicas}}{{.metadata.name}}: {{.status.currentReplicas}} of {{.spec.maxReplicas}}{{"\n"}}{{end}}{{end}}', 'horizontalpodautoscalers')
    Invoke-TkWcheck @('No pod waits for a node', 'empty', '', '20', 'More replicas were requested but cannot start.', 'diagnose-pending-pod', 'tpl', $Tpl_unscheduled, 'pods')
    Invoke-TkEvidence @('CPU limits (pod/container: request, limit). A low CPU limit throttles a busy JVM.', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{range .spec.containers}}{{$n}}/{{.name}}: {{with .resources.requests}}{{with .cpu}}{{.}}{{end}}{{end}}, {{with .resources.limits}}{{with .cpu}}{{.}}{{else}}no limit{{end}}{{else}}no limit{{end}}{{"\n"}}{{end}}{{end}}', 'pods')
    Invoke-TkWcheck @('No container restarted recently', 'empty', '', '20', 'A restarting pod answers slowly or not at all while it starts.', 'diagnose-crashloop', 'tpl', $Tpl_restarts, 'pods')
    Invoke-TkInfoline @('Next: Find WHO gave up: the sidecar log flag UT means the upstream request timed out at that proxy. Then look where the time goes - latency per service in the ''Istio mesh'' dashboard, or a trace (check-distributed-tracing). A chain of services needs the OUTER timeout to be the longest.')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
