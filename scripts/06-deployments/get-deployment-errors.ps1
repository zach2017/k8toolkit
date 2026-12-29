# =============================================================================
# get-deployment-errors.ps1 - Show what is wrong with one Deployment (rollout conditions, missing replicas, failing pods, warnings).
#
# Category  : 06-deployments (Deployments and Workloads)
# Operation : read-only
# Help      : .\get-deployment-errors.ps1 --help   (or get-deployment-errors.bat /?)
#
# Generated from registry/06-deployments.yaml by tools/generate.py.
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
  get-deployment-errors  (version 1.0.0, category 06-deployments)

PURPOSE
  Show what is wrong with one Deployment (rollout conditions, missing
  replicas, failing pods, warnings).

SIMPLE EXPLANATION
  Errors are the incident reports of the store: something went wrong and
  somebody wrote down what they saw. This script reads the current errors
  and shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current errors.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-deployment-errors.sh --name VALUE [OPTIONS]
  Windows       get-deployment-errors.bat --name VALUE [OPTIONS]
  PowerShell    .\get-deployment-errors.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Deployment name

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
    ./get-deployment-errors.sh --namespace demo --name grocery-api
    ./get-deployment-errors.sh --namespace demo --name grocery-api --output json
  Windows
    get-deployment-errors.bat --namespace demo --name grocery-api
    get-deployment-errors.bat --namespace demo --name grocery-api --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployment <name> -o name
  kubectl get deployment <name> -o go-template=<fields>
  kubectl get pods --selector=<sel> -o go-template=<fields>
  kubectl get events --field-selector=type=Warning --sort-by=.lastTimestamp -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list deployment
  get, list pods

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  diagnose-deployment, get-pod-errors, get-deployment-events,
  check-deployment-readiness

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
  https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
  https://kubernetes.io/docs/concepts/workloads/controllers/job/
  https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/
============================================================
'@
Initialize-Tk @{ Name = 'get-deployment-errors'; Purpose = 'Show what is wrong with one Deployment (rollout conditions, missing replicas, failing pods, warnings).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Deployment name'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_selector_of = (@'
{{$first := true}}{{range $k, $v := .spec.selector.matchLabels}}{{if not $first}},{{end}}{{$k}}={{$v}}{{$first = false}}{{end}}
'@) -replace "`r", ''

$Tpl_ready_of = (@'
{{or .status.readyReplicas 0}}/{{or .spec.replicas 0}}
'@) -replace "`r", ''

$Tpl_dep_bad_conditions = (@'
{{range .status.conditions}}{{if or (and (eq .type "Available") (ne .status "True")) (and (eq .type "Progressing") (ne .status "True")) (and (eq .type "ReplicaFailure") (eq .status "True"))}}{{.type}}={{.status}} ({{.reason}}): {{.message}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_bad_containers = (@'
{{range $p := .items}}{{range .status.containerStatuses}}{{if or (and .state.waiting (ne .state.waiting.reason "ContainerCreating") (ne .state.waiting.reason "PodInitializing")) (and .state.terminated (ne .state.terminated.reason "Completed"))}}{{$p.metadata.name}}/{{.name}}: {{if .state.waiting}}{{.state.waiting.reason}}{{with .state.waiting.message}} - {{printf "%.120s" .}}{{end}}{{else}}{{.state.terminated.reason}} (exit {{.state.terminated.exitCode}}){{end}}{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_not_ready_pods = (@'
{{range .items}}{{$n := .metadata.name}}{{if eq .status.phase "Running"}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}} is Running but not Ready{{"\n"}}{{end}}{{end}}{{else if ne .status.phase "Succeeded"}}{{$n}} is {{.status.phase}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Deployment errors')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Deployment', "$($Opt['name'])")
    Invoke-TkCheck @('The Deployment exists', 'ok', '', '6', 'No Deployment with this name in the namespace.', 'get-deployments', 'kn', 'get', 'deployment', "$($Opt['name'])", '-o', 'name')
    $Opt['sel'] = Get-TkValueTry @('tpl', $Tpl_selector_of, 'deployment', "$($Opt['name'])")
    Invoke-TkShow @('Ready replicas', 'tpl', $Tpl_ready_of, 'deployment', "$($Opt['name'])")
    Invoke-TkWcheck @('Rollout conditions are healthy', 'empty', '', '9', 'Available should be True, Progressing should be True, ReplicaFailure should not be True.', 'get-deployment-status get-deployment-events', 'tpl', $Tpl_dep_bad_conditions, 'deployment', "$($Opt['name'])")
    if ($Opt['sel']) {
        Invoke-TkWcheck @('No container of its pods is in an error state', 'empty', '', '15', 'These containers are waiting or have stopped with an error.', 'get-pod-errors diagnose-pod get-previous-logs', 'tpl', $Tpl_bad_containers, 'pods', "--selector=$($Opt['sel'])")
        Invoke-TkWcheck @('All of its pods are Ready', 'empty', '', '15', 'Pods that are not Ready receive no traffic from Services.', 'get-pod-conditions diagnose-probe-failure', 'tpl', $Tpl_not_ready_pods, 'pods', "--selector=$($Opt['sel'])")
    }
    Invoke-TkEvidence @("Latest warning events that mention '$($Opt['name'])' (newest last)", 'last', '15', 'grep', "$($Opt['name'])", 'tpl', '{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}', 'events', '--field-selector=type=Warning', '--sort-by=.lastTimestamp')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
