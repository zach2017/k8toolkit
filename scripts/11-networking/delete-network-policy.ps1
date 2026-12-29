# =============================================================================
# delete-network-policy.ps1 - Delete a NetworkPolicy after confirmation.
#
# Category  : 11-networking (Networking and Connectivity)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\delete-network-policy.ps1 --help   (or delete-network-policy.bat /?)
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
  delete-network-policy  (version 1.0.0, category 11-networking)

PURPOSE
  Delete a NetworkPolicy after confirmation.

SIMPLE EXPLANATION
  A NetworkPolicy is like a staff-only sign on a door: it says who may walk
  through and who may not. This script removes network policies after asking
  for confirmation.

WHEN TO USE
  - The network policy is no longer needed.

USAGE
  Linux/macOS   ./delete-network-policy.sh --name VALUE [OPTIONS]
  Windows       delete-network-policy.bat --name VALUE [OPTIONS]
  PowerShell    .\delete-network-policy.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Policy name

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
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
    ./delete-network-policy.sh --namespace demo --name default-deny --dry-run
    ./delete-network-policy.sh --namespace demo --name default-deny --yes
  Windows
    delete-network-policy.bat --namespace demo --name default-deny --dry-run
    delete-network-policy.bat --namespace demo --name default-deny --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get networkpolicy <name> -o name
  kubectl delete networkpolicy <name> (adds --dry-run=server with --dry-run)

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list networkpolicy
  delete networkpolicy

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.
  - User cancellation (exit 18): the confirmation was answered with "no".

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  get-network-policies, create-network-policy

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
Initialize-Tk @{ Name = 'delete-network-policy'; Purpose = 'Delete a NetworkPolicy after confirmation.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Policy name'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not (Test-TkOk @('kn', 'get', 'networkpolicy', "$($Opt['name'])", '-o', 'name'))) {
        Invoke-TkFail @('6', "NetworkPolicy '$($Opt['name'])' was not found in namespace '$(Get-TkVal 'NS')'.")
    }
    Invoke-TkDestroy @("Delete networkpolicy/$($Opt['name'])", 'delete', 'networkpolicy', "$($Opt['name'])")
    Invoke-TkNote @('If this was the only policy selecting some pods, those pods now accept traffic from everywhere again.')
}

Start-Tk { Invoke-Main }
