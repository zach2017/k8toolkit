# =============================================================================
# create-role-binding.ps1 - Give a Role (or a ClusterRole, limited to one namespace) to users, groups or service accounts.
#
# Category  : 15-rbac (Kubernetes RBAC)
# Operation : CHANGE (modifies resources)
# Help      : .\create-role-binding.ps1 --help   (or create-role-binding.bat /?)
#
# Generated from registry/15-rbac.yaml by tools/generate.py.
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
  create-role-binding  (version 1.0.0, category 15-rbac)

PURPOSE
  Give a Role (or a ClusterRole, limited to one namespace) to users, groups
  or service accounts.

SIMPLE EXPLANATION
  RBAC is like the job descriptions of the store: a cashier may open the
  till, only the manager may open the safe. This script creates new
  permission rules from the options you give it.

WHEN TO USE
  - You need a new permission rule.

USAGE
  Linux/macOS   ./create-role-binding.sh --name VALUE [OPTIONS]
  Windows       create-role-binding.bat --name VALUE [OPTIONS]
  PowerShell    .\create-role-binding.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          RoleBinding name

OPTIONAL ARGUMENTS
  --role VALUE          Role of this namespace to grant
  --cluster-role VALUE  ClusterRole to grant inside this namespace (for
                        example view or edit)
  --user VALUE          User name as the cluster knows it (repeatable)
  --group VALUE         Group name (repeatable); for AKS with Entra ID this
                        is the group object ID
  --service-account VALUE
                        Service account as NAMESPACE:NAME (repeatable)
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
    ./create-role-binding.sh --namespace demo --name jane-read-only --role tk-read-only-developer --user jane@example.com
    ./create-role-binding.sh --namespace demo --name ci-deployer --role tk-deployment-automation --service-account demo:ci-deployer --dry-run
    ./create-role-binding.sh --namespace demo --name developers-view --cluster-role view --group developers
  Windows
    create-role-binding.bat --namespace demo --name jane-read-only --role tk-read-only-developer --user jane@example.com
    create-role-binding.bat --namespace demo --name ci-deployer --role tk-deployment-automation --service-account demo:ci-deployer --dry-run
    create-role-binding.bat --namespace demo --name developers-view --cluster-role view --group developers

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl create rolebinding <name> [--role=<role>] [--clusterrole=<cluster-role>] [--user=<_>]
  [--group=<_>] [--serviceaccount=<_>] --dry-run=client -o yaml | kubectl apply -f -

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The role of an existing binding cannot be changed; delete the binding and
  create it again.
  User and group names are whatever your cluster's sign-in system sends. On
  AKS with Microsoft Entra ID, users are object IDs or UPNs and groups are
  object IDs.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch rolebinding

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  create-role, get-role-bindings, check-user-permission,
  check-service-account-permission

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
  docs/32-Security-Best-Practices.md
  https://kubernetes.io/docs/reference/access-authn-authz/rbac/
  https://kubernetes.io/docs/reference/access-authn-authz/authorization/
  https://kubernetes.io/docs/concepts/security/rbac-good-practices/
============================================================
'@
Initialize-Tk @{ Name = 'create-role-binding'; Purpose = 'Give a Role (or a ClusterRole, limited to one namespace) to users, groups or service accounts.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'RoleBinding name'
Add-TkArg 'role' 'value' '' 'k8sname' 0 'Role of this namespace to grant'
Add-TkArg 'cluster-role' 'value' '' 'str' 0 'ClusterRole to grant inside this namespace (for example view or edit)'
Add-TkArg 'user' 'multi' '' 'str' 0 'User name as the cluster knows it (repeatable)'
Add-TkArg 'group' 'multi' '' 'str' 0 'Group name (repeatable); for AKS with Entra ID this is the group object ID'
Add-TkArg 'service-account' 'multi' '' 'str' 0 'Service account as NAMESPACE:NAME (repeatable)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkOneof @('role', 'cluster-role')
    if ((-not $Opt['user']) -and (-not $Opt['group']) -and (-not $Opt['service-account'])) {
        Invoke-TkFail @('2', 'Give at least one subject: --user, --group or --service-account NAMESPACE:NAME.')
    }
    if ("$($Opt['cluster-role'])" -ceq 'cluster-admin') {
        Invoke-TkWarn @('Granting cluster-admin inside a namespace gives full control of that namespace, including its Secrets and RBAC.')
    }
    $a = @("Create or update rolebinding/$($Opt['name'])", 'rolebinding', "$($Opt['name'])")
    if ($Opt['role']) { $a += "--role=$($Opt['role'])" }
    if ($Opt['cluster-role']) { $a += "--clusterrole=$($Opt['cluster-role'])" }
    foreach ($i in (Get-TkItems $Opt['user'])) { $a += "--user=$($i)" }
    foreach ($i in (Get-TkItems $Opt['group'])) { $a += "--group=$($i)" }
    foreach ($i in (Get-TkItems $Opt['service-account'])) { $a += "--serviceaccount=$($i)" }
    Invoke-TkEnsure $a
}

Start-Tk { Invoke-Main }
