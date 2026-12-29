# =============================================================================
# verify-keda-http-addon.ps1 - Verify that the KEDA HTTP add-on is installed correctly - release deployed, pods ready, nothing crashing, not exposed by accident.
#
# Category  : 48-optional-components (Optional components)
# Operation : read-only
# Help      : .\verify-keda-http-addon.ps1 --help   (or verify-keda-http-addon.bat /?)
#
# Generated from registry/48-optional-components.yaml by tools/generate.py.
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
  verify-keda-http-addon  (version 1.0.0, category 48-optional-components)

PURPOSE
  Verify that the KEDA HTTP add-on is installed correctly - release
  deployed, pods ready, nothing crashing, not exposed by accident.

SIMPLE EXPLANATION
  Optional components are like extra counters a store may add (a coffee bar,
  a pharmacy): useful, but the store runs without them. This script proves
  that the optional components really work as intended, using evidence
  instead of assumptions.

WHEN TO USE
  - Right after an installation or change.
  - Before you tell someone it works.

USAGE
  Linux/macOS   ./verify-keda-http-addon.sh [OPTIONS]
  Windows       verify-keda-http-addon.bat [OPTIONS]
  PowerShell    .\verify-keda-http-addon.ps1 [OPTIONS]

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
    ./verify-keda-http-addon.sh
    ./verify-keda-http-addon.sh --output json
  Windows
    verify-keda-http-addon.bat
    verify-keda-http-addon.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  helm list --namespace=<namespace> --filter=^<release>$ --no-headers
  kubectl get pods --namespace=<namespace> --selector=app.kubernetes.io/part-of=keda-add-ons-http -o
  name
  kubectl get pods --namespace=<namespace> --selector=app.kubernetes.io/part-of=keda-add-ons-http -o
  go-template=<fields>
  kubectl get services --namespace=<namespace> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Needs KEDA. Route traffic to the add-on's interceptor Service and describe
  the workload with an HTTPScaledObject (see the add-on's documentation); a
  plain ScaledObject is not enough for HTTP scale-to-zero.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get, list pods
  get, list services

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.

RELATED SCRIPTS
  get-keda-http-addon-status, get-keda-http-addon-errors,
  install-keda-http-addon, upgrade-keda-http-addon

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
  docs/36-Production-Readiness.md
  https://www.rabbitmq.com/docs
  https://external-secrets.io/latest/
  https://strimzi.io/documentation/
  https://argo-cd.readthedocs.io/en/stable/
============================================================
'@
Initialize-Tk @{ Name = 'verify-keda-http-addon'; Purpose = 'Verify that the KEDA HTTP add-on is installed correctly - release deployed, pods ready, nothing crashing, not exposed by accident.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_not_ready_pods = (@'
{{range .items}}{{$n := .metadata.name}}{{if eq .status.phase "Running"}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}} is Running but not Ready{{"\n"}}{{end}}{{end}}{{else if ne .status.phase "Succeeded"}}{{$n}} is {{.status.phase}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_waiting = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{$c := .name}}{{with .state.waiting}}{{if and (ne .reason "PodInitializing") (ne .reason "ContainerCreating")}}{{$n}}/{{$c}}: {{.reason}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_restarts = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{if gt .restartCount 3}}{{$n}}/{{.name}}: {{.restartCount}} restarts{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkLreport @('Verification of keda-http-addon')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'VER.keda_http.namespace')")
    Invoke-TkCheck @('The Helm release is deployed', 'match', 'deployed', '13', 'The release is missing, failed or pending.', 'install-keda-http-addon diagnose-helm', 'h', 'list', "--namespace=$(Get-TkVal 'VER.keda_http.namespace')", "--filter=^$(Get-TkVal 'VER.keda_http.release')`$", '--no-headers')
    Invoke-TkCheck @('Pods of the component exist', 'nonempty', '', '6', 'No pod with the label app.kubernetes.io/part-of=keda-add-ons-http.', 'install-keda-http-addon', 'k', 'get', 'pods', "--namespace=$(Get-TkVal 'VER.keda_http.namespace')", '--selector=app.kubernetes.io/part-of=keda-add-ons-http', '-o', 'name')
    Invoke-TkCheck @('Every pod is ready', 'empty', '', '15', 'Pods that are not ready.', 'get-keda-http-addon-errors', 'ctpl', $Tpl_not_ready_pods, 'pods', "--namespace=$(Get-TkVal 'VER.keda_http.namespace')", '--selector=app.kubernetes.io/part-of=keda-add-ons-http')
    Invoke-TkCheck @('No container is blocked or crashing', 'empty', '', '15', 'Containers that cannot run.', 'get-keda-http-addon-errors diagnose-pod', 'ctpl', $Tpl_waiting, 'pods', "--namespace=$(Get-TkVal 'VER.keda_http.namespace')", '--selector=app.kubernetes.io/part-of=keda-add-ons-http')
    Invoke-TkWcheck @('No container restarted often', 'empty', '', '20', 'More than three restarts.', 'diagnose-crashloop diagnose-oom', 'ctpl', $Tpl_restarts, 'pods', "--namespace=$(Get-TkVal 'VER.keda_http.namespace')", '--selector=app.kubernetes.io/part-of=keda-add-ons-http')
    Invoke-TkWcheck @('No Service of the namespace is exposed outside the cluster', 'empty', '', '20', 'Services of type NodePort or LoadBalancer in this namespace. Administration interfaces should stay inside the cluster.', 'get-service-status', 'ctpl', '{{range .items}}{{if ne .spec.type "ClusterIP"}}{{.metadata.name}} ({{.spec.type}}){{"\n"}}{{end}}{{end}}', 'services', "--namespace=$(Get-TkVal 'VER.keda_http.namespace')")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
