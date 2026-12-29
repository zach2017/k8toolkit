# =============================================================================
# diagnose-oom.ps1 - Diagnose containers that were killed for using too much memory - who, when, and the limits in force.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-oom.ps1 --help   (or diagnose-oom.bat /?)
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
  diagnose-oom  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose containers that were killed for using too much memory - who,
  when, and the limits in force.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-oom.sh [OPTIONS]
  Windows       diagnose-oom.bat [OPTIONS]
  PowerShell    .\diagnose-oom.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --pod VALUE           Look at this pod only (default: every pod in the
                        namespace)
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
    ./diagnose-oom.sh --namespace demo
    ./diagnose-oom.sh --namespace demo --pod java-api-server-7d9c8b6f5d-abcde
  Windows
    diagnose-oom.bat --namespace demo
    diagnose-oom.bat --namespace demo --pod java-api-server-7d9c8b6f5d-abcde

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pods [<sel>] -o go-template=<fields>
  kubectl get nodes -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Current use: get-pod-resource-usage (needs the metrics API). Over time:
  the dashboard 'Java applications' or the query
  container_memory_working_set_bytes.
  Java: the JVM sizes its heap from the container limit (75 percent in the
  toolkit's images). Heap is not everything - threads, metaspace and buffers
  need room too. Raise the limit rather than the heap share.
  A container with a sidecar has TWO memory budgets: the application's and
  istio-proxy's.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pods
  get, list nodes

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
  get-oom-killed-pods, check-deployment-resources, get-pod-resource-usage,
  diagnose-crashloop, diagnose-node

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
Initialize-Tk @{ Name = 'diagnose-oom'; Purpose = 'Diagnose containers that were killed for using too much memory - who, when, and the limits in force.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'pod' 'value' '' 'k8sname' 0 'Look at this pod only (default: every pod in the namespace)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_oom = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{$c := .name}}{{$r := .restartCount}}{{with .lastState.terminated}}{{if eq .reason "OOMKilled"}}{{$n}}/{{$c}}: killed at {{.finishedAt}} (restarts: {{$r}}){{"\n"}}{{end}}{{end}}{{with .state.terminated}}{{if eq .reason "OOMKilled"}}{{$n}}/{{$c}}: killed at {{.finishedAt}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_mem_limits = (@'
{{range .items}}{{$n := .metadata.name}}{{range .spec.containers}}{{$n}}/{{.name}}: request {{with .resources.requests}}{{with .memory}}{{.}}{{end}}{{end}} limit {{with .resources.limits}}{{with .memory}}{{.}}{{end}}{{end}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['sel'] = ''
    if ($Opt['pod']) {
        $Opt['sel'] = "--field-selector=metadata.name=$($Opt['pod'])"
    }
    Invoke-TkReport @('Out-of-memory diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    $a = @('No container was killed for memory (OOMKilled)', 'empty', '', '15', 'The kernel killed these containers because they used more memory than their limit. The application did not crash by itself, so its own log usually just stops.', 'check-deployment-resources get-pod-resource-usage', 'tpl', $Tpl_oom, 'pods')
    if ($Opt['pod']) { $a += "$($Opt['sel'])" }
    Invoke-TkCheck $a
    $a = @('Memory requests and limits (pod/container)', 'tpl', $Tpl_mem_limits, 'pods')
    if ($Opt['pod']) { $a += "$($Opt['sel'])" }
    Invoke-TkEvidence $a
    Invoke-TkWcheck @('No node reports memory pressure', 'empty', '', '20', 'A node that runs out of memory evicts pods - also pods that stayed below their own limit.', 'diagnose-node get-node-capacity', 'ctpl', '{{range .items}}{{$n := .metadata.name}}{{range .status.conditions}}{{if and (eq .type "MemoryPressure") (eq .status "True")}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}', 'nodes')
    $a = @('No pod was evicted', 'empty', '', '20', 'Evicted pods (the node needed the memory or disk space back).', 'get-pods get-pod-events', 'tpl', '{{range .items}}{{if eq .status.reason "Evicted"}}{{.metadata.name}}: {{printf "%.160s" .status.message}}{{"\n"}}{{end}}{{end}}', 'pods')
    if ($Opt['pod']) { $a += "$($Opt['sel'])" }
    Invoke-TkWcheck $a
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
