# =============================================================================
# get-pod-probes.ps1 - Show the startup, readiness and liveness probes of each container.
#
# Category  : 07-pods (Pod Management)
# Operation : read-only
# Help      : .\get-pod-probes.ps1 --help   (or get-pod-probes.bat /?)
#
# Generated from registry/07-pods.yaml by tools/generate.py.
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
  get-pod-probes  (version 1.0.0, category 07-pods)

PURPOSE
  Show the startup, readiness and liveness probes of each container.

SIMPLE EXPLANATION
  A pod is like one employee at a workstation: the place where the work
  actually happens. This script reads the current pods and shows them, so
  you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current pods.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-pod-probes.sh --pod VALUE [OPTIONS]
  Windows       get-pod-probes.bat --pod VALUE [OPTIONS]
  PowerShell    .\get-pod-probes.ps1 --pod VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --pod VALUE           Pod name

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, text, json, yaml, csv,
                        markdown, html (default: profile value, else table)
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
    ./get-pod-probes.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q
    ./get-pod-probes.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q --output json
  Windows
    get-pod-probes.bat --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q
    get-pod-probes.bat --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl get pod <pod> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A container without a readiness probe is treated as ready as soon as it
  starts, even when the application inside is not.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list pod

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
  check-deployment-readiness, check-deployment-liveness,
  diagnose-probe-failure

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
  https://kubernetes.io/docs/concepts/workloads/pods/
  https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/
============================================================
'@
Initialize-Tk @{ Name = 'get-pod-probes'; Purpose = 'Show the startup, readiness and liveness probes of each container.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'pod' 'value' '' 'k8sname' 1 'Pod name'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html' 0 'Output format: table, text, json, yaml, csv, markdown, html (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_probes = (@'
{{define "probe"}}{{if .httpGet}}httpGet{{"\t"}}{{.httpGet.scheme}} {{.httpGet.path}} port {{.httpGet.port}}{{else if .tcpSocket}}tcpSocket{{"\t"}}port {{.tcpSocket.port}}{{else if .exec}}exec{{"\t"}}{{range .exec.command}}{{.}} {{end}}{{else if .grpc}}grpc{{"\t"}}port {{.grpc.port}}{{else}}unknown{{"\t"}}{{end}}{{"\t"}}{{.initialDelaySeconds}}{{"\t"}}{{.periodSeconds}}{{"\t"}}{{.timeoutSeconds}}{{"\t"}}{{.failureThreshold}}{{"\n"}}{{end}}{{range $c := .spec.containers}}{{with $c.startupProbe}}{{$c.name}}{{"\t"}}startup{{"\t"}}{{template "probe" .}}{{end}}{{with $c.readinessProbe}}{{$c.name}}{{"\t"}}readiness{{"\t"}}{{template "probe" .}}{{end}}{{with $c.livenessProbe}}{{$c.name}}{{"\t"}}liveness{{"\t"}}{{template "probe" .}}{{end}}{{if not (or $c.startupProbe $c.readinessProbe $c.livenessProbe)}}{{$c.name}}{{"\t"}}(no probes configured){{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkTable @('CONTAINER,PROBE,TYPE,TARGET,INITIAL-DELAY,PERIOD,TIMEOUT,FAILURE-THRESHOLD', 'tpl', $Tpl_probes, 'pod', "$($Opt['pod'])")
}

Start-Tk { Invoke-Main }
