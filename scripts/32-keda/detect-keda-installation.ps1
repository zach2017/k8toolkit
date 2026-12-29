# =============================================================================
# detect-keda-installation.ps1 - Find out whether KEDA is installed, by whom (Helm or the AKS add-on) and which parts run.
#
# Category  : 32-keda (KEDA (event-driven autoscaling))
# Operation : read-only
# Help      : .\detect-keda-installation.ps1 --help   (or detect-keda-installation.bat /?)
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
  detect-keda-installation  (version 1.0.0, category 32-keda)

PURPOSE
  Find out whether KEDA is installed, by whom (Helm or the AKS add-on) and
  which parts run.

SIMPLE EXPLANATION
  KEDA is like the supervisor who calls extra cashiers when the queue gets
  long and sends them home when it is quiet - even down to zero. This script
  works with KEDA components.

WHEN TO USE
  - You need to work with KEDA components.

USAGE
  Linux/macOS   ./detect-keda-installation.sh [OPTIONS]
  Windows       detect-keda-installation.bat [OPTIONS]
  PowerShell    .\detect-keda-installation.ps1 [OPTIONS]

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
    ./detect-keda-installation.sh
    ./detect-keda-installation.sh --output json
  Windows
    detect-keda-installation.bat
    detect-keda-installation.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  helm list --all-namespaces --filter=keda --no-headers
  kubectl get deployments --all-namespaces --selector=app in
  (keda-operator,keda-operator-metrics-apiserver,keda-admission-webhooks) -o go-template=<fields>
  kubectl get customresourcedefinitions -o name
  kubectl get scaledobjects.keda.sh --all-namespaces -o name
  kubectl get apiservice v1beta1.external.metrics.k8s.io -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get, list deployments
  get, list apiservice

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
  get-keda-status, get-keda-version, get-aks-keda-status,
  check-keda-prerequisites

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
Initialize-Tk @{ Name = 'detect-keda-installation'; Purpose = 'Find out whether KEDA is installed, by whom (Helm or the AKS add-on) and which parts run.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('KEDA installation')
    Invoke-TkShow @('State', 'fn', 'tk_component_state', 'keda')
    Invoke-TkWcheck @('KEDA is self-managed (not the AKS add-on)', 'fail', '', '17', 'AKS manages KEDA here (in kube-system). Do not install, upgrade or remove it with Helm.', 'get-aks-keda-status', 'fn', 'tk_component_managed', 'keda')
    Invoke-TkShow @('Helm releases named keda*', 'h', 'list', '--all-namespaces', '--filter=keda', '--no-headers')
    Invoke-TkShow @('KEDA workloads', 'ctpl', '{{range .items}}{{.metadata.namespace}}/{{.metadata.name}} ready={{.status.readyReplicas}}/{{.spec.replicas}} image={{range .spec.template.spec.containers}}{{.image}} {{end}}{{"\n"}}{{end}}', 'deployments', '--all-namespaces', '--selector=app in (keda-operator,keda-operator-metrics-apiserver,keda-admission-webhooks)')
    Invoke-TkShow @('KEDA CRDs installed', 'count', 'grep', 'keda\.sh', 'k', 'get', 'customresourcedefinitions', '-o', 'name')
    Invoke-TkShow @('ScaledObjects in the cluster', 'count', 'k', 'get', 'scaledobjects.keda.sh', '--all-namespaces', '-o', 'name')
    Invoke-TkShow @('External metrics API', 'ctpl', '{{range .status.conditions}}{{if eq .type "Available"}}Available={{.status}}{{end}}{{end}} served by {{with .spec.service}}{{.namespace}}/{{.name}}{{end}}', 'apiservice', 'v1beta1.external.metrics.k8s.io')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
