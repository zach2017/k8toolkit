# =============================================================================
# check-keda-prerequisites.ps1 - Check that this cluster and this computer are ready for a self-managed KEDA installation.
#
# Category  : 32-keda (KEDA (event-driven autoscaling))
# Operation : read-only
# Help      : .\check-keda-prerequisites.ps1 --help   (or check-keda-prerequisites.bat /?)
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
  check-keda-prerequisites  (version 1.0.0, category 32-keda)

PURPOSE
  Check that this cluster and this computer are ready for a self-managed
  KEDA installation.

SIMPLE EXPLANATION
  KEDA is like the supervisor who calls extra cashiers when the queue gets
  long and sends them home when it is quiet - even down to zero. This script
  inspects the KEDA components and tells you PASS or FAIL for each thing it
  looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-keda-prerequisites.sh [OPTIONS]
  Windows       check-keda-prerequisites.bat [OPTIONS]
  PowerShell    .\check-keda-prerequisites.ps1 [OPTIONS]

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
    ./check-keda-prerequisites.sh
    ./check-keda-prerequisites.sh --output json
  Windows
    check-keda-prerequisites.bat
    check-keda-prerequisites.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get --raw=/version
  kubectl auth can-i create customresourcedefinitions.apiextensions.k8s.io
  kubectl get apiservice v1beta1.metrics.k8s.io -o name
  kubectl get apiservice v1beta1.external.metrics.k8s.io -o name

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  create selfsubjectaccessreviews / selfsubjectrulesreviews
  get, list apiservice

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
  detect-keda-installation, add-keda-repository, install-keda,
  install-metrics-server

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
Initialize-Tk @{ Name = 'check-keda-prerequisites'; Purpose = 'Check that this cluster and this computer are ready for a self-managed KEDA installation.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('KEDA prerequisites')
    Invoke-TkField @('Pinned KEDA version', "$(Get-TkVal 'VER.keda.version')")
    Invoke-TkShow @('Kubernetes version of the cluster', 'fn', 'tk_k8s_server_version')
    Invoke-TkShow @('KEDA already present', 'fn', 'tk_component_state', 'keda')
    Invoke-TkCheck @('Helm is installed', 'ok', '', '3', 'Helm was not found.', 'check-helm install-local-tool', 'fn', 'tk_tool_at_least', 'helm')
    Invoke-TkCheck @('The cluster answers', 'ok', '', '4', 'The API server did not answer.', 'check-cluster-access', 'k', 'get', '--raw=/version')
    Invoke-TkCheck @('You may create CustomResourceDefinitions', 'eq', 'yes', '5', 'Installing KEDA needs cluster administrator rights.', 'check-user-permission', 'k', 'auth', 'can-i', 'create', 'customresourcedefinitions.apiextensions.k8s.io')
    Invoke-TkWcheck @('KEDA is not managed by the platform (AKS add-on)', 'fail', '', '17', 'AKS already manages KEDA here. Use it; do not install a second one.', 'get-aks-keda-status detect-keda-installation', 'fn', 'tk_component_managed', 'keda')
    Invoke-TkWcheck @('No other KEDA is installed', 'fail', '', '17', 'A KEDA installation exists. Upgrade it instead of installing another.', 'detect-keda-installation upgrade-keda', 'fn', 'tk_component_installed', 'keda')
    Invoke-TkWcheck @('The resource metrics API works (needed for CPU and memory triggers)', 'ok', '', '6', 'No metrics API: cpu and memory triggers will not work.', 'install-metrics-server check-metrics-api', 'k', 'get', 'apiservice', 'v1beta1.metrics.k8s.io', '-o', 'name')
    Invoke-TkWcheck @('No other external metrics provider is registered', 'fail', '', '17', 'Another component already serves external.metrics.k8s.io. Only one provider can; KEDA would replace it.', 'get-cluster-addons', 'k', 'get', 'apiservice', 'v1beta1.external.metrics.k8s.io', '-o', 'name')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
