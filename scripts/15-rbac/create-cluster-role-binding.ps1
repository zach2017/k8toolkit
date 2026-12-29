# =============================================================================
# create-cluster-role-binding.ps1 - Give a ClusterRole to users, groups or service accounts for the WHOLE cluster.
#
# Category  : 15-rbac (Kubernetes RBAC)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\create-cluster-role-binding.ps1 --help   (or create-cluster-role-binding.bat /?)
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
  create-cluster-role-binding  (version 1.0.0, category 15-rbac)

PURPOSE
  Give a ClusterRole to users, groups or service accounts for the WHOLE
  cluster.

SIMPLE EXPLANATION
  RBAC is like the job descriptions of the store: a cashier may open the
  till, only the manager may open the safe. This script creates new
  permission rules from the options you give it.

WHEN TO USE
  - You need a new permission rule.

USAGE
  Linux/macOS   ./create-cluster-role-binding.sh --name VALUE --cluster-role VALUE [OPTIONS]
  Windows       create-cluster-role-binding.bat --name VALUE --cluster-role VALUE [OPTIONS]
  PowerShell    .\create-cluster-role-binding.ps1 --name VALUE --cluster-role VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          ClusterRoleBinding name
  --cluster-role VALUE  ClusterRole to grant

OPTIONAL ARGUMENTS
  --user VALUE          User name as the cluster knows it (repeatable)
  --group VALUE         Group name (repeatable)
  --service-account VALUE
                        Service account as NAMESPACE:NAME (repeatable)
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
    ./create-cluster-role-binding.sh --name monitoring-reader --cluster-role tk-monitoring-reader --service-account monitoring:prometheus
    ./create-cluster-role-binding.sh --name platform-admins --cluster-role cluster-admin --group platform-admins --dry-run
  Windows
    create-cluster-role-binding.bat --name monitoring-reader --cluster-role tk-monitoring-reader --service-account monitoring:prometheus
    create-cluster-role-binding.bat --name platform-admins --cluster-role cluster-admin --group platform-admins --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl create clusterrolebinding <name> --clusterrole=<cluster-role> [--user=<_>] [--group=<_>]
  [--serviceaccount=<_>] --dry-run=client -o yaml | kubectl apply -f -

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: required (cluster-admin or equivalent).
  A cluster-wide binding applies to every namespace, including ones created
  later. Use create-role-binding when one namespace is enough.
  Granting cluster-admin always asks for confirmation (or --yes).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch clusterrolebinding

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
  get-cluster-role-bindings, create-cluster-role, create-role-binding,
  generate-security-report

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
Initialize-Tk @{ Name = 'create-cluster-role-binding'; Purpose = 'Give a ClusterRole to users, groups or service accounts for the WHOLE cluster.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'str' 1 'ClusterRoleBinding name'
Add-TkArg 'cluster-role' 'value' '' 'str' 1 'ClusterRole to grant'
Add-TkArg 'user' 'multi' '' 'str' 0 'User name as the cluster knows it (repeatable)'
Add-TkArg 'group' 'multi' '' 'str' 0 'Group name (repeatable)'
Add-TkArg 'service-account' 'multi' '' 'str' 0 'Service account as NAMESPACE:NAME (repeatable)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ((-not $Opt['user']) -and (-not $Opt['group']) -and (-not $Opt['service-account'])) {
        Invoke-TkFail @('2', 'Give at least one subject: --user, --group or --service-account NAMESPACE:NAME.')
    }
    if ("$($Opt['cluster-role'])" -ceq 'cluster-admin') {
        Invoke-TkWarn @('cluster-admin allows EVERYTHING in the cluster: reading every Secret, deleting every namespace, changing RBAC.')
        Invoke-TkConfirm @("Grant cluster-admin for the whole cluster with binding '$($Opt['name'])'?")
    }
    $a = @("Create or update clusterrolebinding/$($Opt['name'])", 'clusterrolebinding', "$($Opt['name'])", "--clusterrole=$($Opt['cluster-role'])")
    foreach ($i in (Get-TkItems $Opt['user'])) { $a += "--user=$($i)" }
    foreach ($i in (Get-TkItems $Opt['group'])) { $a += "--group=$($i)" }
    foreach ($i in (Get-TkItems $Opt['service-account'])) { $a += "--serviceaccount=$($i)" }
    Invoke-TkCensure $a
}

Start-Tk { Invoke-Main }
