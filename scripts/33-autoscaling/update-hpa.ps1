# =============================================================================
# update-hpa.ps1 - Change the replica limits of a HorizontalPodAutoscaler.
#
# Category  : 33-autoscaling (Autoscaling and load tests)
# Operation : CHANGE (modifies resources)
# Help      : .\update-hpa.ps1 --help   (or update-hpa.bat /?)
#
# Generated from registry/33-autoscaling.yaml by tools/generate.py.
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
  update-hpa  (version 1.0.0, category 33-autoscaling)

PURPOSE
  Change the replica limits of a HorizontalPodAutoscaler.

SIMPLE EXPLANATION
  Autoscaling is like opening more tills when the queues grow and closing
  them again when the store is quiet. This script changes existing
  autoscaling rules.

WHEN TO USE
  - A setting must change.

USAGE
  Linux/macOS   ./update-hpa.sh --name VALUE --min-replicas VALUE --max-replicas VALUE [OPTIONS]
  Windows       update-hpa.bat --name VALUE --min-replicas VALUE --max-replicas VALUE [OPTIONS]
  PowerShell    .\update-hpa.ps1 --name VALUE --min-replicas VALUE --max-replicas VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the HorizontalPodAutoscaler
  --min-replicas VALUE  Fewest replicas
  --max-replicas VALUE  Most replicas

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
    ./update-hpa.sh --namespace demo --name grocery-api --min-replicas 2 --max-replicas 10 --dry-run
    ./update-hpa.sh --namespace demo --name grocery-api --min-replicas 2 --max-replicas 10
  Windows
    update-hpa.bat --namespace demo --name grocery-api --min-replicas 2 --max-replicas 10 --dry-run
    update-hpa.bat --namespace demo --name grocery-api --min-replicas 2 --max-replicas 10

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get horizontalpodautoscaler <name> -o go-template=<fields>
  kubectl patch horizontalpodautoscaler <name> --type=merge --patch-file=<tmp>/hpa-patch.json (adds
  --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list horizontalpodautoscaler
  patch horizontalpodautoscaler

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
  get-hpa, describe-hpa, update-scaled-object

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
  docs/26-KEDA-Autoscaling.md
  https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/
  https://kubernetes.io/docs/tasks/debug/debug-cluster/resource-metrics-pipeline/
  https://keda.sh/docs/latest/concepts/scaling-deployments/
============================================================
'@
Initialize-Tk @{ Name = 'update-hpa'; Purpose = 'Change the replica limits of a HorizontalPodAutoscaler.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the HorizontalPodAutoscaler'
Add-TkArg 'min-replicas' 'value' '' 'posint' 1 'Fewest replicas'
Add-TkArg 'max-replicas' 'value' '' 'posint' 1 'Most replicas'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_hpa_patch = (@'
{"spec": {"minReplicas": %{min-replicas|int}, "maxReplicas": %{max-replicas|int}}}
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['keda'] = Get-TkValueTry @('tpl', '{{with .metadata.labels}}{{with index . "scaledobject.keda.sh/name"}}{{.}}{{end}}{{end}}', 'horizontalpodautoscaler', "$($Opt['name'])")
    if ($Opt['keda']) {
        Invoke-TkFail @('17', "HPA $($Opt['name']) belongs to the KEDA ScaledObject '$($Opt['keda'])'. KEDA overwrites changes to it: use update-scaled-object --name $($Opt['keda']).")
    }
    Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/hpa-patch.json", $Tpl_hpa_patch)
    Invoke-TkMutate @("Set HPA $($Opt['name']) to $($Opt['min-replicas'])-$($Opt['max-replicas']) replicas", 'patch', 'horizontalpodautoscaler', "$($Opt['name'])", '--type=merge', "--patch-file=$(Get-TkVal 'TMP')/hpa-patch.json")
}

Start-Tk { Invoke-Main }
