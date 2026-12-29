# =============================================================================
# uninstall-redis.ps1 - Remove the demonstration Redis and its Secret (all cached data is lost).
#
# Category  : 48-optional-components (Optional components)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\uninstall-redis.ps1 --help   (or uninstall-redis.bat /?)
#
# Generated from registry/48-optional-components.yaml by tools/generate.py.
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
  uninstall-redis  (version 1.0.0, category 48-optional-components)

PURPOSE
  Remove the demonstration Redis and its Secret (all cached data is lost).

SIMPLE EXPLANATION
  Optional components are like extra counters a store may add (a coffee bar,
  a pharmacy): useful, but the store runs without them. This script removes
  the optional components from the cluster after asking for confirmation.

WHEN TO USE
  - The component is no longer needed.
  - You are cleaning up a demonstration.

USAGE
  Linux/macOS   ./uninstall-redis.sh [OPTIONS]
  Windows       uninstall-redis.bat [OPTIONS]
  PowerShell    .\uninstall-redis.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./uninstall-redis.sh --dry-run
    ./uninstall-redis.sh --yes
  Windows
    uninstall-redis.bat --dry-run
    uninstall-redis.bat --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get deployment redis --namespace=<rns> -o go-template=<fields>
  kubectl get deployment redis --namespace=<rns> -o name
  kubectl delete deployment/redis service/redis secret/redis-auth --namespace=<rns>
  --ignore-not-found (adds --dry-run=server with --dry-run)

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: likely.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list deployment
  delete deployment

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - User cancellation (exit 18): the confirmation was answered with "no".

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  install-redis, get-redis-status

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
  docs/36-Production-Readiness.md
  https://www.rabbitmq.com/docs
  https://external-secrets.io/latest/
  https://strimzi.io/documentation/
  https://argo-cd.readthedocs.io/en/stable/
============================================================
'@
Initialize-Tk @{ Name = 'uninstall-redis'; Purpose = 'Remove the demonstration Redis and its Secret (all cached data is lost).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['rns'] = "$(Get-TkVal 'VER.redis.namespace')"
    $Opt['own'] = Get-TkValueTry @('ctpl', '{{with .metadata.labels}}{{index . "app.kubernetes.io/managed-by"}}{{end}}', 'deployment', 'redis', "--namespace=$($Opt['rns'])")
    if (-not (Test-TkOk @('k', 'get', 'deployment', 'redis', "--namespace=$($Opt['rns'])", '-o', 'name'))) {
        Invoke-TkNote @("No Deployment redis in namespace $($Opt['rns']). Nothing to remove.")
    } else {
        if ("$($Opt['own'])" -cne 'k8s-platform-toolkit') {
            Invoke-TkFail @('16', "Deployment redis in namespace $($Opt['rns']) was not installed by this toolkit. Not deleting it.")
        }
        Invoke-TkCdestroy @("Delete the Redis Deployment, Service and Secret in namespace $($Opt['rns'])", 'delete', 'deployment/redis', 'service/redis', 'secret/redis-auth', "--namespace=$($Opt['rns'])", '--ignore-not-found')
    }
}

Start-Tk { Invoke-Main }
