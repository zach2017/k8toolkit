# =============================================================================
# describe-scaled-object.ps1 - Show one ScaledObject in full - specification, conditions and the HPA KEDA made for it.
#
# Category  : 32-keda (KEDA (event-driven autoscaling))
# Operation : read-only
# Help      : .\describe-scaled-object.ps1 --help   (or describe-scaled-object.bat /?)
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
  describe-scaled-object  (version 1.0.0, category 32-keda)

PURPOSE
  Show one ScaledObject in full - specification, conditions and the HPA KEDA
  made for it.

SIMPLE EXPLANATION
  KEDA is like the supervisor who calls extra cashiers when the queue gets
  long and sends them home when it is quiet - even down to zero. This script
  prints the full details of one KEDA component, including recent events, so
  you can read its whole story.

WHEN TO USE
  - A KEDA component misbehaves and the short list is not enough.
  - You want to see settings and recent events together.

USAGE
  Linux/macOS   ./describe-scaled-object.sh --name VALUE [OPTIONS]
  Windows       describe-scaled-object.bat --name VALUE [OPTIONS]
  PowerShell    .\describe-scaled-object.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the ScaledObject

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text (default: profile value, else
                        text)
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
    ./describe-scaled-object.sh --namespace demo --name java-api-server
  Windows
    describe-scaled-object.bat --namespace demo --name java-api-server

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl get scaledobjects.keda.sh <name> -o yaml
  kubectl get horizontalpodautoscalers --selector=scaledobject.keda.sh/name=<name>
  --ignore-not-found

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list scaledobjects
  get, list horizontalpodautoscalers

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
  get-scaled-objects, check-keda-scaler, describe-hpa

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
Initialize-Tk @{ Name = 'describe-scaled-object'; Purpose = 'Show one ScaledObject in full - specification, conditions and the HPA KEDA made for it.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the ScaledObject'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkKn @('get', 'scaledobjects.keda.sh', "$($Opt['name'])", '-o', 'yaml')
    Invoke-TkNote @('')
    Invoke-TkNote @('HorizontalPodAutoscaler made by KEDA:')
    Invoke-TkKn @('get', 'horizontalpodautoscalers', "--selector=scaledobject.keda.sh/name=$($Opt['name'])", '--ignore-not-found')
}

Start-Tk { Invoke-Main }
