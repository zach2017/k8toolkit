# =============================================================================
# get-keda-metrics-server.ps1 - Show the state of KEDA's metrics API server (it serves trigger values to the HPAs).
#
# Category  : 32-keda (KEDA (event-driven autoscaling))
# Operation : read-only
# Help      : .\get-keda-metrics-server.ps1 --help   (or get-keda-metrics-server.bat /?)
#
# Generated from registry/32-keda.yaml by tools/generate.py.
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
  get-keda-metrics-server  (version 1.0.0, category 32-keda)

PURPOSE
  Show the state of KEDA's metrics API server (it serves trigger values to
  the HPAs).

SIMPLE EXPLANATION
  KEDA is like the supervisor who calls extra cashiers when the queue gets
  long and sends them home when it is quiet - even down to zero. This script
  reads the current KEDA components and shows them, so you can see what
  exists and how it is doing.

WHEN TO USE
  - You want to see the current KEDA components.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-keda-metrics-server.sh [OPTIONS]
  Windows       get-keda-metrics-server.bat [OPTIONS]
  PowerShell    .\get-keda-metrics-server.ps1 [OPTIONS]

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
    ./get-keda-metrics-server.sh
    ./get-keda-metrics-server.sh --output json
  Windows
    get-keda-metrics-server.bat
    get-keda-metrics-server.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployments --all-namespaces --selector=app=keda-operator-metrics-apiserver -o name
  kubectl get deployments --all-namespaces --selector=app=keda-operator-metrics-apiserver -o
  go-template=<fields>
  kubectl get pods --all-namespaces --selector=app=keda-operator-metrics-apiserver -o
  go-template=<fields>
  kubectl logs --namespace=<keda_namespace> --selector=app=keda-operator-metrics-apiserver
  --since=30m --tail=2000

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  On AKS with the KEDA add-on the components run in kube-system; the
  Deployment and pod lines find them there, the log line looks in
  KEDA_NAMESPACE of your profile.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list deployments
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
  get-keda-status, get-keda-errors, get-keda-logs, detect-keda-installation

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
  docs/26-KEDA-Autoscaling.md
  https://keda.sh/docs/latest/concepts/scaling-deployments/
  https://keda.sh/docs/latest/reference/scaledobject-spec/
  https://keda.sh/docs/latest/scalers/
  https://learn.microsoft.com/azure/aks/keda-about
============================================================
'@
Initialize-Tk @{ Name = 'get-keda-metrics-server'; Purpose = 'Show the state of KEDA''s metrics API server (it serves trigger values to the HPAs).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('KEDA: keda-operator-metrics-apiserver')
    Invoke-TkCheck @('The Deployment exists', 'nonempty', '', '6', 'No Deployment with the label app=keda-operator-metrics-apiserver. KEDA is not installed, or installed under other names.', 'detect-keda-installation install-keda', 'k', 'get', 'deployments', '--all-namespaces', '--selector=app=keda-operator-metrics-apiserver', '-o', 'name')
    Invoke-TkCheck @('Every replica is ready', 'empty', '', '15', 'Without it every KEDA-made HPA shows ''unknown'' and stops scaling between 1 and N.', 'get-keda-logs get-keda-errors', 'ctpl', '{{range .items}}{{if ne .status.readyReplicas .spec.replicas}}{{.metadata.namespace}}/{{.metadata.name}} {{.status.readyReplicas}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}', 'deployments', '--all-namespaces', '--selector=app=keda-operator-metrics-apiserver')
    Invoke-TkShow @('Image', 'ctpl', '{{range .items}}{{range .spec.template.spec.containers}}{{.image}} {{end}}{{end}}', 'deployments', '--all-namespaces', '--selector=app=keda-operator-metrics-apiserver')
    Invoke-TkShow @('Pods', 'ctpl', '{{range .items}}{{.metadata.namespace}}/{{.metadata.name}} {{.status.phase}} restarts={{range .status.containerStatuses}}{{.restartCount}} {{end}}{{"\n"}}{{end}}', 'pods', '--all-namespaces', '--selector=app=keda-operator-metrics-apiserver')
    Invoke-TkWcheck @('No recent error lines in its log', 'empty', '', '20', 'The component logged errors.', 'get-keda-logs', 'last', '10', 'grep', '(error|ERROR)', 'k', 'logs', "--namespace=$(Get-TkVal 'CFG.KEDA_NAMESPACE')", '--selector=app=keda-operator-metrics-apiserver', '--since=30m', '--tail=2000')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
