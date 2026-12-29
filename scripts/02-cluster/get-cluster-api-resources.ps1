# =============================================================================
# get-cluster-api-resources.ps1 - List every resource type the cluster serves (built-in and custom).
#
# Category  : 02-cluster (Cluster Management)
# Operation : read-only
# Help      : .\get-cluster-api-resources.ps1 --help   (or get-cluster-api-resources.bat /?)
#
# Generated from registry/02-cluster.yaml by tools/generate.py.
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
  get-cluster-api-resources  (version 1.0.0, category 02-cluster)

PURPOSE
  List every resource type the cluster serves (built-in and custom).

SIMPLE EXPLANATION
  A cluster is like the whole grocery store: many departments working
  together under one roof. This script reads the current cluster parts and
  shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current cluster parts.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-cluster-api-resources.sh [OPTIONS]
  Windows       get-cluster-api-resources.bat [OPTIONS]
  PowerShell    .\get-cluster-api-resources.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --api-group VALUE     Only this API group, for example networking.istio.io
  --namespaced          Only namespaced resource types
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
    ./get-cluster-api-resources.sh
    ./get-cluster-api-resources.sh --api-group networking.istio.io
    ./get-cluster-api-resources.sh --namespaced
  Windows
    get-cluster-api-resources.bat
    get-cluster-api-resources.bat --api-group networking.istio.io
    get-cluster-api-resources.bat --namespaced

EXPECTED OUTPUT
  One row per resource type: name, short names, API version, namespaced or
  not, kind.

WHAT IT RUNS
  kubectl api-resources [--api-group=<api-group>] [--namespaced=true] --sort-by=name

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  API discovery (allowed for every authenticated user by default).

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
  get-cluster-api-versions, get-cluster-crds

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
  https://kubernetes.io/docs/concepts/overview/components/
  https://kubernetes.io/docs/tasks/debug/debug-cluster/
  https://kubernetes.io/docs/reference/using-api/health-checks/
============================================================
'@
Initialize-Tk @{ Name = 'get-cluster-api-resources'; Purpose = 'List every resource type the cluster serves (built-in and custom).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'api-group' 'value' '' 'str' 0 'Only this API group, for example networking.istio.io'
Add-TkArg 'namespaced' 'flag' '' '' 0 'Only namespaced resource types'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $a = @('api-resources')
    if ($Opt['api-group']) { $a += "--api-group=$($Opt['api-group'])" }
    if ($Opt['namespaced']) { $a += '--namespaced=true' }
    $a += '--sort-by=name'
    Invoke-TkK $a
}

Start-Tk { Invoke-Main }
