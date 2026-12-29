# =============================================================================
# apply-network-policy.ps1 - Apply a NetworkPolicy manifest file, with a server-side dry run on request.
#
# Category  : 11-networking (Networking and Connectivity)
# Operation : CHANGE (modifies resources)
# Help      : .\apply-network-policy.ps1 --help   (or apply-network-policy.bat /?)
#
# Generated from registry/11-networking.yaml by tools/generate.py.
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
  apply-network-policy  (version 1.0.0, category 11-networking)

PURPOSE
  Apply a NetworkPolicy manifest file, with a server-side dry run on
  request.

SIMPLE EXPLANATION
  A NetworkPolicy is like a staff-only sign on a door: it says who may walk
  through and who may not. This script sends your description of the network
  policies to the cluster, which creates or updates them to match.

WHEN TO USE
  - You have a manifest file to roll out.

USAGE
  Linux/macOS   ./apply-network-policy.sh --file VALUE [OPTIONS]
  Windows       apply-network-policy.bat --file VALUE [OPTIONS]
  PowerShell    .\apply-network-policy.ps1 --file VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --file VALUE          YAML or JSON manifest file

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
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
    ./apply-network-policy.sh --namespace demo --file ./manifests/network-policies/default-deny.yaml --dry-run
    ./apply-network-policy.sh --namespace demo --file ./manifests/network-policies/default-deny.yaml
  Windows
    apply-network-policy.bat --namespace demo --file .\manifests/network-policies/default-deny.yaml --dry-run
    apply-network-policy.bat --namespace demo --file .\manifests/network-policies/default-deny.yaml

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <file> --field-manager=k8s-platform-toolkit (adds --dry-run=server with
  --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.
  A deny policy takes effect immediately for new connections. Test with
  --dry-run and check-network-policy first.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch networkpolicies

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  create-network-policy, get-network-policies, check-network-policy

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
  https://kubernetes.io/docs/concepts/services-networking/
  https://kubernetes.io/docs/concepts/services-networking/network-policies/
  https://gateway-api.sigs.k8s.io/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-service/
============================================================
'@
Initialize-Tk @{ Name = 'apply-network-policy'; Purpose = 'Apply a NetworkPolicy manifest file, with a server-side dry run on request.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'file' 'value' '' 'file' 1 'YAML or JSON manifest file'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkMutate @("Apply $($Opt['file'])", 'apply', '-f', "$($Opt['file'])", '--field-manager=k8s-platform-toolkit')
}

Start-Tk { Invoke-Main }
