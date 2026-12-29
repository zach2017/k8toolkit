# =============================================================================
# get-namespace-usage.ps1 - Show current CPU and memory use of the pods in a namespace.
#
# Category  : 04-namespaces (Namespace Management)
# Operation : read-only
# Help      : .\get-namespace-usage.ps1 --help   (or get-namespace-usage.bat /?)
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
  get-namespace-usage  (version 1.0.0, category 04-namespaces)

PURPOSE
  Show current CPU and memory use of the pods in a namespace.

SIMPLE EXPLANATION
  A namespace is like one department of the store (bakery, dairy): the same
  building, but its own shelves and its own staff list. This script reads
  the current namespaces and shows them, so you can see what exists and how
  it is doing.

WHEN TO USE
  - You want to see the current namespaces.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-namespace-usage.sh [OPTIONS]
  Windows       get-namespace-usage.bat [OPTIONS]
  PowerShell    .\get-namespace-usage.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --containers          Show each container separately
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./get-namespace-usage.sh --namespace demo
  Windows
    get-namespace-usage.bat --namespace demo

EXPECTED OUTPUT
  One row per pod with CPU in millicores and memory in Mi.

WHAT IT RUNS
  kubectl top pods [--containers]

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list pods in metrics.k8s.io (needs Metrics Server)

COMMON ERRORS
  - Metrics API not available: install Metrics Server
    (install-metrics-server).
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
  get-namespace-quota, get-pod-resource-usage, check-metrics-server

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
Initialize-Tk @{ Name = 'get-namespace-usage'; Purpose = 'Show current CPU and memory use of the pods in a namespace.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'containers' 'flag' '' '' 0 'Show each container separately'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $a = @('top', 'pods')
    if ($Opt['containers']) { $a += '--containers' }
    Invoke-TkKn $a
}

Start-Tk { Invoke-Main }
