# =============================================================================
# create-cluster-role.ps1 - Create or update a ClusterRole (cluster-wide job description).
#
# Category  : 15-rbac (Kubernetes RBAC)
# Operation : CHANGE (modifies resources)
# Help      : .\create-cluster-role.ps1 --help   (or create-cluster-role.bat /?)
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
  create-cluster-role  (version 1.0.0, category 15-rbac)

PURPOSE
  Create or update a ClusterRole (cluster-wide job description).

SIMPLE EXPLANATION
  RBAC is like the job descriptions of the store: a cashier may open the
  till, only the manager may open the safe. This script creates new
  permission rules from the options you give it.

WHEN TO USE
  - You need a new permission rule.

USAGE
  Linux/macOS   ./create-cluster-role.sh --name VALUE --verb VALUE [OPTIONS]
  Windows       create-cluster-role.bat --name VALUE --verb VALUE [OPTIONS]
  PowerShell    .\create-cluster-role.ps1 --name VALUE --verb VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          ClusterRole name
  --verb VALUE          Allowed action (repeatable)

OPTIONAL ARGUMENTS
  --resource VALUE      Resource the verbs apply to (repeatable), for
                        example nodes, namespaces, pods
  --non-resource-url VALUE
                        Non-resource URL path such as /metrics (repeatable)
  --resource-name VALUE Limit the rule to objects with this name
                        (repeatable)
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
    ./create-cluster-role.sh --name node-viewer --verb get --verb list --verb watch --resource nodes
    ./create-cluster-role.sh --name metrics-reader --verb get --non-resource-url /metrics --dry-run
  Windows
    create-cluster-role.bat --name node-viewer --verb get --verb list --verb watch --resource nodes
    create-cluster-role.bat --name metrics-reader --verb get --non-resource-url /metrics --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl create clusterrole <name> [--verb=<_>] [--resource=<_>] [--resource-name=<_>]
  [--non-resource-url=<_>] --dry-run=client -o yaml | kubectl apply -f -

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: required (cluster-admin or equivalent).
  Prefer a namespaced Role whenever the work happens in one namespace.
  Wildcards (*) are not accepted here on purpose.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch clusterrole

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
  create-cluster-role-binding, get-cluster-roles, create-role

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
Initialize-Tk @{ Name = 'create-cluster-role'; Purpose = 'Create or update a ClusterRole (cluster-wide job description).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'str' 1 'ClusterRole name'
Add-TkArg 'verb' 'multi' '' 'enum:get,list,watch,create,update,patch,delete,deletecollection,impersonate,bind,escalate,use,approve,sign' 1 'Allowed action (repeatable)'
Add-TkArg 'resource' 'multi' '' 'str' 0 'Resource the verbs apply to (repeatable), for example nodes, namespaces, pods'
Add-TkArg 'non-resource-url' 'multi' '' 'str' 0 'Non-resource URL path such as /metrics (repeatable)'
Add-TkArg 'resource-name' 'multi' '' 'str' 0 'Limit the rule to objects with this name (repeatable)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ((-not $Opt['resource']) -and (-not $Opt['non-resource-url'])) {
        Invoke-TkFail @('2', 'Give --resource and/or --non-resource-url.')
    }
    $a = @("Create or update clusterrole/$($Opt['name'])", 'clusterrole', "$($Opt['name'])")
    foreach ($i in (Get-TkItems $Opt['verb'])) { $a += "--verb=$($i)" }
    foreach ($i in (Get-TkItems $Opt['resource'])) { $a += "--resource=$($i)" }
    foreach ($i in (Get-TkItems $Opt['resource-name'])) { $a += "--resource-name=$($i)" }
    foreach ($i in (Get-TkItems $Opt['non-resource-url'])) { $a += "--non-resource-url=$($i)" }
    Invoke-TkCensure $a
    Invoke-TkNote @('The ClusterRole grants nothing by itself. Bind it with create-cluster-role-binding (whole cluster) or create-role-binding (one namespace).')
}

Start-Tk { Invoke-Main }
