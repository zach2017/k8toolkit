# =============================================================================
# diagnose-sidecar.ps1 - Diagnose the Istio sidecar of one pod - injected or not and why, ready or not, in sync or not.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-sidecar.ps1 --help   (or diagnose-sidecar.bat /?)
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
  diagnose-sidecar  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose the Istio sidecar of one pod - injected or not and why, ready or
  not, in sync or not.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-sidecar.sh --pod VALUE [OPTIONS]
  Windows       diagnose-sidecar.bat --pod VALUE [OPTIONS]
  PowerShell    .\diagnose-sidecar.ps1 --pod VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --pod VALUE           Pod name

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
    ./diagnose-sidecar.sh --namespace demo --pod java-api-server-7d9c8b6f5d-abcde
  Windows
    diagnose-sidecar.bat --namespace demo --pod java-api-server-7d9c8b6f5d-abcde

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get namespace <ns> -o go-template=<fields>
  kubectl get pod <pod> -o name
  kubectl get pod <pod> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Newer Istio versions run the sidecar as a 'native sidecar' (an init
  container that keeps running); the script looks in both places.
  A Job with a classic sidecar never completes, because the proxy keeps
  running: exclude Jobs from injection or use native sidecars.

REQUIRED DEPENDENCIES
  kubectl
  Optional: istioctl.

REQUIRED PERMISSIONS
  get, list namespace
  get on the non-resource URL /version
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
  check-sidecar-injection, verify-sidecars, get-istio-proxy-logs,
  restart-injected-deployment, diagnose-istio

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
Initialize-Tk @{ Name = 'diagnose-sidecar'; Purpose = 'Diagnose the Istio sidecar of one pod - injected or not and why, ready or not, in sync or not.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'pod' 'value' '' 'k8sname' 1 'Pod name'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_ns_injection = (@'
{{with .metadata.labels}}{{with index . "istio-injection"}}{{.}}{{end}}{{with index . "istio.io/rev"}}rev={{.}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['inj'] = Get-TkValueTry @('ctpl', $Tpl_ns_injection, 'namespace', "$(Get-TkVal 'NS')")
    Invoke-TkReport @('Sidecar diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Pod', "$($Opt['pod'])")
    Invoke-TkField @('Injection label of the namespace', "$($Opt['inj'])")
    Invoke-TkCheck @('The pod exists', 'ok', '', '6', 'No such pod.', 'get-pods', 'kn', 'get', 'pod', "$($Opt['pod'])", '-o', 'name')
    Invoke-TkCheck @('The namespace is labelled for injection', 'nonempty', '', '8', 'Neither istio-injection=enabled nor istio.io/rev is set on the namespace: no pod in it gets a sidecar.', 'enable-sidecar-injection check-sidecar-injection', 'ctpl', $Tpl_ns_injection, 'namespace', "$(Get-TkVal 'NS')")
    Invoke-TkCheck @('The pod does not opt out of injection', 'ne', 'false', '8', 'The pod carries sidecar.istio.io/inject=false, so the injector skips it on purpose.', 'describe-pod', 'tpl', '{{with .metadata.labels}}{{with index . "sidecar.istio.io/inject"}}{{.}}{{end}}{{end}}{{with .metadata.annotations}}{{with index . "sidecar.istio.io/inject"}}{{.}}{{end}}{{end}}', 'pod', "$($Opt['pod'])")
    Invoke-TkCheck @('The pod has an istio-proxy container', 'eq', 'yes', '8', 'No sidecar. If the namespace is labelled, the pod was created BEFORE the label was set: restart its workload.', 'restart-injected-deployment verify-sidecars', 'tpl', '{{$has := "no"}}{{range .spec.containers}}{{if eq .name "istio-proxy"}}{{$has = "yes"}}{{end}}{{end}}{{range .spec.initContainers}}{{if eq .name "istio-proxy"}}{{$has = "yes"}}{{end}}{{end}}{{$has}}', 'pod', "$($Opt['pod'])")
    Invoke-TkCheck @('The istio-proxy container is ready', 'empty', '', '15', 'The sidecar is not ready: it cannot reach istiod, or it has not received its configuration yet. The pod gets no traffic meanwhile.', 'get-istio-proxy-logs verify-istiod', 'tpl', '{{range .status.containerStatuses}}{{if and (eq .name "istio-proxy") (not .ready)}}not ready (restarts: {{.restartCount}}){{end}}{{end}}{{range .status.initContainerStatuses}}{{if and (eq .name "istio-proxy") (not .ready)}}not ready (restarts: {{.restartCount}}){{end}}{{end}}', 'pod', "$($Opt['pod'])")
    Invoke-TkShow @('Proxy image', 'tpl', '{{range .spec.containers}}{{if eq .name "istio-proxy"}}{{.image}}{{end}}{{end}}{{range .spec.initContainers}}{{if eq .name "istio-proxy"}}{{.image}}{{end}}{{end}}', 'pod', "$($Opt['pod'])")
    Invoke-TkWcheck @('The proxy has current configuration', 'nomatch', 'STALE|NOT SENT', '20', 'The proxy did not accept the latest configuration.', 'get-istio-proxy-status', 'grep', "$($Opt['pod'])", 'fn', 'tk_ic', 'proxy-status')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
