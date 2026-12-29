# =============================================================================
# scale-deployment.ps1 - Set the number of replicas of a Deployment.
#
# Category  : 06-deployments (Deployments and Workloads)
# Operation : CHANGE (modifies resources)
# Help      : .\scale-deployment.ps1 --help   (or scale-deployment.bat /?)
#
# Generated from registry/06-deployments.yaml by tools/generate.py.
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
  scale-deployment  (version 1.0.0, category 06-deployments)

PURPOSE
  Set the number of replicas of a Deployment.

SIMPLE EXPLANATION
  A Deployment is like the staffing plan for one counter: it says how many
  employees should be working and which uniform (image) they wear. This
  script changes how many copies are running.

WHEN TO USE
  - Load went up or down.

USAGE
  Linux/macOS   ./scale-deployment.sh --name VALUE --replicas VALUE [OPTIONS]
  Windows       scale-deployment.bat --name VALUE --replicas VALUE [OPTIONS]
  PowerShell    .\scale-deployment.ps1 --name VALUE --replicas VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Deployment name
  --replicas VALUE      Number of replicas

OPTIONAL ARGUMENTS
  --wait                Wait until the new replica count is ready
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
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
    ./scale-deployment.sh --namespace demo --name grocery-api --replicas 3
    ./scale-deployment.sh --namespace demo --name grocery-api --replicas 3 --dry-run
  Windows
    scale-deployment.bat --namespace demo --name grocery-api --replicas 3
    scale-deployment.bat --namespace demo --name grocery-api --replicas 3 --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get horizontalpodautoscalers -o go-template=<fields>
  kubectl get scaledobject.keda.sh <name> -o name
  kubectl scale deployment/<name> --replicas=<replicas> (adds --dry-run=server with --dry-run)
  kubectl rollout status deployment/<name> --timeout=<timeout>s

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.
  A HorizontalPodAutoscaler or KEDA ScaledObject that targets the Deployment
  will change the replica count again. Change the autoscaler instead.
  Helm-managed applications: change replicaCount with upgrade-helm-chart so
  the next upgrade does not revert it.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list horizontalpodautoscalers
  get, list scaledobject
  patch deployment/scale
  get, watch deployment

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
  get-deployment-replicas, get-hpa, pause-scaled-object, watch-replica-count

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
  https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
  https://kubernetes.io/docs/concepts/workloads/controllers/job/
  https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/
============================================================
'@
Initialize-Tk @{ Name = 'scale-deployment'; Purpose = 'Set the number of replicas of a Deployment.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Deployment name'
Add-TkArg 'replicas' 'value' '' 'int' 1 'Number of replicas'
Add-TkArg 'wait' 'flag' '' '' 0 'Wait until the new replica count is ready'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_hpa_for = (@'
{{range .items}}{{if eq .spec.scaleTargetRef.kind "Deployment"}}{{.spec.scaleTargetRef.name}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['hpa'] = Get-TkValueTry @('tpl', $Tpl_hpa_for, 'horizontalpodautoscalers')
    if ((Test-TkOk @('kn', 'get', 'scaledobject.keda.sh', "$($Opt['name'])", '-o', 'name'))) {
        Invoke-TkWarn @("A KEDA ScaledObject named '$($Opt['name'])' exists. KEDA will change the replica count again; pause it first (pause-scaled-object).")
    }
    if ("$($Opt['replicas'])" -ceq '0') {
        Invoke-TkNote @('Scaling to 0 stops the application completely until it is scaled up again.')
    }
    Invoke-TkMutate @("Scale deployment/$($Opt['name']) to $($Opt['replicas']) replica(s)", 'scale', "deployment/$($Opt['name'])", "--replicas=$($Opt['replicas'])")
    if ($Opt['hpa']) {
        Invoke-TkNote @("HorizontalPodAutoscalers in this namespace target: $($Opt['hpa']). An autoscaler overrides manual scaling.")
    }
    if (($Opt['wait']) -and (-not $Opt['dry-run'])) {
        Invoke-TkRolloutWait @("deployment/$($Opt['name'])")
    }
}

Start-Tk { Invoke-Main }
