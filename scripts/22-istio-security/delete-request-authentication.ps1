# =============================================================================
# delete-request-authentication.ps1 - Delete a RequestAuthentication (the workload then no longer checks tokens).
#
# Category  : 22-istio-security (Istio JWT validation and authorization policies)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\delete-request-authentication.ps1 --help   (or delete-request-authentication.bat /?)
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
  delete-request-authentication  (version 1.0.0, category 22-istio-security)

PURPOSE
  Delete a RequestAuthentication (the workload then no longer checks
  tokens).

SIMPLE EXPLANATION
  An AuthorizationPolicy is like the rule sheet at a staff door: which badge
  may do what in this department. This script removes authorization policies
  after asking for confirmation.

WHEN TO USE
  - The authorization policy is no longer needed.

USAGE
  Linux/macOS   ./delete-request-authentication.sh --name VALUE [OPTIONS]
  Windows       delete-request-authentication.bat --name VALUE [OPTIONS]
  PowerShell    .\delete-request-authentication.ps1 --name VALUE [OPTIONS]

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
    ./delete-request-authentication.sh --namespace demo --name partner-api --dry-run
    ./delete-request-authentication.sh --namespace demo --name partner-api --yes
  Windows
    delete-request-authentication.bat --namespace demo --name partner-api --dry-run
    delete-request-authentication.bat --namespace demo --name partner-api --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get authorizationpolicies.security.istio.io -o go-template=<fields>
  kubectl delete requestauthentications.security.istio.io <name> (adds --dry-run=server with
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
  delete requestauthentications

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
  get-request-authentication, get-authorization-policies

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
Initialize-Tk @{ Name = 'delete-request-authentication'; Purpose = 'Delete a RequestAuthentication (the workload then no longer checks tokens).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the policy object'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['needs'] = Get-TkValueTry @('tpl', '{{range .items}}{{$n := .metadata.name}}{{range .spec.rules}}{{range .from}}{{if .source.requestPrincipals}}{{$n}}{{"\n"}}{{end}}{{end}}{{range .when}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}', 'authorizationpolicies.security.istio.io')
    if ($Opt['needs']) {
        Invoke-TkWarn @("AuthorizationPolicies in namespace $(Get-TkVal 'NS') have token rules. Without a RequestAuthentication no request has a token identity, so those rules can never match (requests get HTTP 403).")
    }
    Invoke-TkDestroy @("Delete RequestAuthentication $($Opt['name'])", 'delete', 'requestauthentications.security.istio.io', "$($Opt['name'])")
}

Start-Tk { Invoke-Main }
