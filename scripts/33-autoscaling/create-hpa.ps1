# =============================================================================
# create-hpa.ps1 - Create or update a HorizontalPodAutoscaler that scales a Deployment on CPU and/or memory use.
#
# Category  : 33-autoscaling (Autoscaling and load tests)
# Operation : CHANGE (modifies resources)
# Help      : .\create-hpa.ps1 --help   (or create-hpa.bat /?)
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
  create-hpa  (version 1.0.0, category 33-autoscaling)

PURPOSE
  Create or update a HorizontalPodAutoscaler that scales a Deployment on CPU
  and/or memory use.

SIMPLE EXPLANATION
  Autoscaling is like opening more tills when the queues grow and closing
  them again when the store is quiet. This script creates new autoscaling
  rules from the options you give it.

WHEN TO USE
  - You need a new autoscaling rule.

USAGE
  Linux/macOS   ./create-hpa.sh --name VALUE [OPTIONS]
  Windows       create-hpa.bat --name VALUE [OPTIONS]
  PowerShell    .\create-hpa.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the HorizontalPodAutoscaler

OPTIONAL ARGUMENTS
  --deployment VALUE    Deployment to scale (default: the same as --name)
  --min-replicas VALUE  Fewest replicas [default: 1]
  --max-replicas VALUE  Most replicas [default: 5]
  --cpu-percent VALUE   Target CPU use in percent of the CPU request
  --memory-percent VALUE
                        Target memory use in percent of the memory request
  --scale-down-window VALUE
                        Seconds of lower load before scaling down [default:
                        120]
  --force               Create it although a KEDA ScaledObject already
                        scales the Deployment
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
    ./create-hpa.sh --namespace demo --name grocery-api --cpu-percent 70 --min-replicas 1 --max-replicas 5 --dry-run
    ./create-hpa.sh --namespace demo --name grocery-api --cpu-percent 70 --memory-percent 80 --max-replicas 8
  Windows
    create-hpa.bat --namespace demo --name grocery-api --cpu-percent 70 --min-replicas 1 --max-replicas 5 --dry-run
    create-hpa.bat --namespace demo --name grocery-api --cpu-percent 70 --memory-percent 80 --max-replicas 8

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get deployment <deployment> -o name
  kubectl get scaledobjects.keda.sh -o go-template=<fields>
  kubectl get deployment <deployment> -o go-template=<fields>
  kubectl apply -f <generated manifest: HorizontalPodAutoscaler>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The target is a percentage of the REQUEST: with a CPU request of 200m and
  --cpu-percent 70 the HPA aims for 140m per pod on average.
  Needs the resource metrics API (check-metrics-api). CPU and memory can
  never scale to zero; for that use KEDA with a queue, Prometheus or cron
  trigger.
  Memory is a poor scaling signal for Java: the heap seldom shrinks, so the
  HPA scales up and never down. Prefer CPU or request rate.
  Remove a fixed replica count from your Helm values (replicaCount: null),
  or every 'helm upgrade' resets the number the HPA chose.
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list deployment
  get, list scaledobjects
  get, create, patch horizontalpodautoscaler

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
  get-hpa, describe-hpa, check-scaling-target, create-scaled-object,
  delete-hpa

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
Initialize-Tk @{ Name = 'create-hpa'; Purpose = 'Create or update a HorizontalPodAutoscaler that scales a Deployment on CPU and/or memory use.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the HorizontalPodAutoscaler'
Add-TkArg 'deployment' 'value' '' 'k8sname' 0 'Deployment to scale (default: the same as --name)'
Add-TkArg 'min-replicas' 'value' '1' 'posint' 0 'Fewest replicas'
Add-TkArg 'max-replicas' 'value' '5' 'posint' 0 'Most replicas'
Add-TkArg 'cpu-percent' 'value' '' 'posint' 0 'Target CPU use in percent of the CPU request'
Add-TkArg 'memory-percent' 'value' '' 'posint' 0 'Target memory use in percent of the memory request'
Add-TkArg 'scale-down-window' 'value' '120' 'int' 0 'Seconds of lower load before scaling down'
Add-TkArg 'force' 'flag' '' '' 0 'Create it although a KEDA ScaledObject already scales the Deployment'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_hpa = (@'
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: %{deployment}
  minReplicas: %{min-replicas|int}
  maxReplicas: %{max-replicas|int}
  metrics:
    - type: Resource #?cpu-percent
      resource: #?cpu-percent
        name: cpu #?cpu-percent
        target: {type: Utilization, averageUtilization: %{cpu-percent|int}} #?cpu-percent
    - type: Resource #?memory-percent
      resource: #?memory-percent
        name: memory #?memory-percent
        target: {type: Utilization, averageUtilization: %{memory-percent|int}} #?memory-percent
  behavior:
    scaleDown:
      stabilizationWindowSeconds: %{scale-down-window|int}
'@) -replace "`r", ''

function Invoke-Main {
    if (-not $Opt['deployment']) { $Opt['deployment'] = "$($Opt['name'])" }
    if ((-not $Opt['cpu-percent']) -and (-not $Opt['memory-percent'])) {
        $Opt['cpu-percent'] = '70'
    }
    if (-not (Test-TkOk @('kn', 'get', 'deployment', "$($Opt['deployment'])", '-o', 'name'))) {
        Invoke-TkFail @('6', "Deployment $($Opt['deployment']) was not found in namespace $(Get-TkVal 'NS').")
    }
    $Opt['so'] = Get-TkValueTry @('tpl', "{{range .items}}{{if eq .spec.scaleTargetRef.name `"$($Opt['deployment'])`"}}{{.metadata.name}}{{`"\n`"}}{{end}}{{end}}", 'scaledobjects.keda.sh')
    if ($Opt['so']) {
        if (-not $Opt['force']) {
            Invoke-TkFail @('17', "Deployment $($Opt['deployment']) is already scaled by the KEDA ScaledObject '$($Opt['so'])'. Two autoscalers on one workload fight each other. Change the ScaledObject instead, or pass --force.")
        }
        Invoke-TkWarn @("ScaledObject '$($Opt['so'])' also scales $($Opt['deployment']). Expect the replica count to jump.")
    }
    $Opt['req'] = Get-TkValueTry @('tpl', '{{range .spec.template.spec.containers}}{{with .resources.requests}}{{with .cpu}}cpu {{end}}{{with .memory}}memory {{end}}{{end}}{{end}}', 'deployment', "$($Opt['deployment'])")
    if (-not $Opt['req']) {
        Invoke-TkWarn @("The containers of $($Opt['deployment']) have no resource requests. A percentage target needs a request to compare with; the HPA will show '<unknown>' until you set one (see check-deployment-resources).")
    }
    Invoke-TkApply @($Tpl_hpa)
}

Start-Tk { Invoke-Main }
