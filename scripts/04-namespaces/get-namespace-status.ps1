# =============================================================================
# get-namespace-status.ps1 - Summarise one namespace (phase, labels, workloads, pods by state and warnings).
#
# Category  : 04-namespaces (Namespace Management)
# Operation : read-only
# Help      : .\get-namespace-status.ps1 --help   (or get-namespace-status.bat /?)
#
# Generated from registry/04-namespaces.yaml by tools/generate.py.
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
  get-namespace-status  (version 1.0.0, category 04-namespaces)

PURPOSE
  Summarise one namespace (phase, labels, workloads, pods by state and
  warnings).

SIMPLE EXPLANATION
  A namespace is like one department of the store (bakery, dairy): the same
  building, but its own shelves and its own staff list. This script reads
  the current namespaces and shows them, so you can see what exists and how
  it is doing.

WHEN TO USE
  - You want to see the current namespaces.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-namespace-status.sh [OPTIONS]
  Windows       get-namespace-status.bat [OPTIONS]
  PowerShell    .\get-namespace-status.ps1 [OPTIONS]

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
    ./get-namespace-status.sh --namespace demo
    ./get-namespace-status.sh --namespace demo --output json
  Windows
    get-namespace-status.bat --namespace demo
    get-namespace-status.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get namespace <ns> -o jsonpath={.status.phase}
  kubectl get namespace <ns> -o go-template=<fields>
  kubectl get pods -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list namespace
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
  get-namespace-resources, get-namespace-errors, diagnose-namespace,
  generate-namespace-report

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
  https://kubernetes.io/docs/concepts/overview/working-with-objects/namespaces/
  https://kubernetes.io/docs/concepts/policy/resource-quotas/
  https://kubernetes.io/docs/concepts/security/pod-security-admission/
============================================================
'@
Initialize-Tk @{ Name = 'get-namespace-status'; Purpose = 'Summarise one namespace (phase, labels, workloads, pods by state and warnings).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_one_per_item = (@'
{{range .items}}x{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_bad_containers = (@'
{{range $p := .items}}{{range .status.containerStatuses}}{{if or (and .state.waiting (ne .state.waiting.reason "ContainerCreating") (ne .state.waiting.reason "PodInitializing")) (and .state.terminated (ne .state.terminated.reason "Completed"))}}{{$p.metadata.name}}/{{.name}}: {{if .state.waiting}}{{.state.waiting.reason}}{{else}}{{.state.terminated.reason}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Namespace status')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkCheck @('The namespace exists and is Active', 'eq', 'Active', '6', 'The namespace is missing or is being deleted (Terminating).', 'list-namespaces', 'k', 'get', 'namespace', "$(Get-TkVal 'NS')", '-o', 'jsonpath={.status.phase}')
    Invoke-TkShow @('Istio injection label', 'ctpl', '{{with .metadata.labels}}{{or (index . "istio-injection") (index . "istio.io/rev") "(none)"}}{{end}}', 'namespace', "$(Get-TkVal 'NS')")
    Invoke-TkShow @('Pod Security level (enforce)', 'ctpl', '{{with .metadata.labels}}{{or (index . "pod-security.kubernetes.io/enforce") "(none)"}}{{end}}', 'namespace', "$(Get-TkVal 'NS')")
    Invoke-TkStat @('Deployments', 'deployments', 'count', 'tpl', $Tpl_one_per_item, 'deployments')
    Invoke-TkStat @('StatefulSets', 'statefulSets', 'count', 'tpl', $Tpl_one_per_item, 'statefulsets')
    Invoke-TkStat @('Services', 'services', 'count', 'tpl', $Tpl_one_per_item, 'services')
    Invoke-TkStat @('Running pods', 'runningPods', 'count', 'tpl', $Tpl_one_per_item, 'pods', '--field-selector=status.phase=Running')
    Invoke-TkStat @('Pending pods', 'pendingPods', 'count', 'tpl', $Tpl_one_per_item, 'pods', '--field-selector=status.phase=Pending')
    Invoke-TkStat @('Failed pods', 'failedPods', 'count', 'tpl', $Tpl_one_per_item, 'pods', '--field-selector=status.phase=Failed')
    Invoke-TkStat @('Warning events', 'warningEvents', 'count', 'tpl', $Tpl_one_per_item, 'events', '--field-selector=type=Warning')
    Invoke-TkWcheck @('No container is in an error state', 'empty', '', '15', 'Containers that are waiting or terminated with an error.', 'get-pod-errors diagnose-namespace', 'tpl', $Tpl_bad_containers, 'pods')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
