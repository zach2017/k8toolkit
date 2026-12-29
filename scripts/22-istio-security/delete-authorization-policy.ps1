# =============================================================================
# delete-authorization-policy.ps1 - Delete an AuthorizationPolicy.
#
# Category  : 22-istio-security (Istio JWT validation and authorization policies)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\delete-authorization-policy.ps1 --help   (or delete-authorization-policy.bat /?)
#
# Generated from registry/22-istio-security.yaml by tools/generate.py.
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
  delete-authorization-policy  (version 1.0.0, category 22-istio-security)

PURPOSE
  Delete an AuthorizationPolicy.

SIMPLE EXPLANATION
  An AuthorizationPolicy is like the rule sheet at a staff door: which badge
  may do what in this department. This script removes authorization policies
  after asking for confirmation.

WHEN TO USE
  - The authorization policy is no longer needed.

USAGE
  Linux/macOS   ./delete-authorization-policy.sh --name VALUE [OPTIONS]
  Windows       delete-authorization-policy.bat --name VALUE [OPTIONS]
  PowerShell    .\delete-authorization-policy.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the policy object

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
    ./delete-authorization-policy.sh --namespace demo --name api-readers --dry-run
    ./delete-authorization-policy.sh --namespace demo --name api-readers --yes
  Windows
    delete-authorization-policy.bat --namespace demo --name api-readers --dry-run
    delete-authorization-policy.bat --namespace demo --name api-readers --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get authorizationpolicies.security.istio.io <name> -o go-template=<fields>
  kubectl delete authorizationpolicies.security.istio.io <name> (adds --dry-run=server with
  --dry-run)

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list authorizationpolicies
  delete authorizationpolicies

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
  get-authorization-policies, test-authorization-policy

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
  docs/17-Istio-Security.md
  https://istio.io/latest/docs/concepts/security/
  https://istio.io/latest/docs/reference/config/security/request_authentication/
  https://istio.io/latest/docs/reference/config/security/authorization-policy/
  https://istio.io/latest/docs/tasks/security/authorization/authz-jwt/
============================================================
'@
Initialize-Tk @{ Name = 'delete-authorization-policy'; Purpose = 'Delete an AuthorizationPolicy.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the policy object'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['act'] = Get-TkValueTry @('tpl', '{{or .spec.action "ALLOW"}}', 'authorizationpolicies.security.istio.io', "$($Opt['name'])")
    if ("$($Opt['act'])" -ceq 'ALLOW') {
        Invoke-TkWarn @('Deleting an ALLOW policy can LOCK callers out: if other ALLOW policies (or a default deny) remain for the workload, requests that only this policy allowed are now refused with HTTP 403.')
    }
    if ("$($Opt['act'])" -ceq 'DENY') {
        Invoke-TkWarn @('Deleting a DENY policy OPENS access that it blocked.')
    }
    Invoke-TkDestroy @("Delete AuthorizationPolicy $($Opt['name'])", 'delete', 'authorizationpolicies.security.istio.io', "$($Opt['name'])")
}

Start-Tk { Invoke-Main }
