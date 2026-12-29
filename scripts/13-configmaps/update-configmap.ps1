# =============================================================================
# update-configmap.ps1 - Set or remove individual keys of an existing ConfigMap without touching the other keys.
#
# Category  : 13-configmaps (ConfigMaps)
# Operation : CHANGE (modifies resources)
# Help      : .\update-configmap.ps1 --help   (or update-configmap.bat /?)
#
# Generated from registry/13-configmaps.yaml by tools/generate.py.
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
  update-configmap  (version 1.0.0, category 13-configmaps)

PURPOSE
  Set or remove individual keys of an existing ConfigMap without touching
  the other keys.

SIMPLE EXPLANATION
  A ConfigMap is like the notice sheet taped next to a till: opening hours,
  prices of the day - settings anyone may read. This script changes existing
  ConfigMaps.

WHEN TO USE
  - A setting must change.

USAGE
  Linux/macOS   ./update-configmap.sh --name VALUE [OPTIONS]
  Windows       update-configmap.bat --name VALUE [OPTIONS]
  PowerShell    .\update-configmap.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          ConfigMap name

OPTIONAL ARGUMENTS
  --data VALUE          Key to set, as KEY=VALUE (repeatable)
  --remove-key VALUE    Key to remove (repeatable)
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
    ./update-configmap.sh --namespace demo --name demo-config --data greeting=hi --dry-run
    ./update-configmap.sh --namespace demo --name demo-config --data greeting=hi --remove-key obsolete
  Windows
    update-configmap.bat --namespace demo --name demo-config --data greeting=hi --dry-run
    update-configmap.bat --namespace demo --name demo-config --data greeting=hi --remove-key obsolete

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get configmap <name> -o name
  kubectl patch configmap <name> --type=merge --patch-file=<tmp>/cm-patch.yaml (adds
  --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  ConfigMaps created by Helm should be changed through the chart values, or
  the next upgrade reverts the change.
  An immutable ConfigMap cannot be changed; create a new one.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list configmap
  patch configmap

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
  create-configmap, describe-configmap, restart-deployment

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
  https://kubernetes.io/docs/concepts/configuration/configmap/
  https://kubernetes.io/docs/tasks/configure-pod-container/configure-pod-configmap/
============================================================
'@
Initialize-Tk @{ Name = 'update-configmap'; Purpose = 'Set or remove individual keys of an existing ConfigMap without touching the other keys.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'ConfigMap name'
Add-TkArg 'data' 'multi' '' 'kv' 0 'Key to set, as KEY=VALUE (repeatable)'
Add-TkArg 'remove-key' 'multi' '' 'str' 0 'Key to remove (repeatable)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_cm_patch = (@'
data:
  %{k}: %{v|q}                    #*data
  %{item}: null                   #*remove-key
'@) -replace "`r", ''

function Invoke-Main {
    if ((-not $Opt['data']) -and (-not $Opt['remove-key'])) {
        Invoke-TkFail @('2', 'Nothing to change. Give --data KEY=VALUE and/or --remove-key KEY.')
    }
    if (-not (Test-TkOk @('kn', 'get', 'configmap', "$($Opt['name'])", '-o', 'name'))) {
        Invoke-TkFail @('6', "ConfigMap '$($Opt['name'])' was not found in namespace '$(Get-TkVal 'NS')'. Create it with create-configmap.")
    }
    Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/cm-patch.yaml", $Tpl_cm_patch)
    Invoke-TkMutate @("Update configmap/$($Opt['name'])", 'patch', 'configmap', "$($Opt['name'])", '--type=merge', "--patch-file=$(Get-TkVal 'TMP')/cm-patch.yaml")
    Invoke-TkNote @('Mounted files update by themselves within about a minute. Environment variables only change when the pods restart (restart-deployment).')
}

Start-Tk { Invoke-Main }
