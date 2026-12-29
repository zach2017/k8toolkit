# =============================================================================
# update-service.ps1 - Change the type, pod selector, labels or annotations of a Service.
#
# Category  : 10-services (Services)
# Operation : CHANGE (modifies resources)
# Help      : .\update-service.ps1 --help   (or update-service.bat /?)
#
# Generated from registry/10-services.yaml by tools/generate.py.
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
  update-service  (version 1.0.0, category 10-services)

PURPOSE
  Change the type, pod selector, labels or annotations of a Service.

SIMPLE EXPLANATION
  A Service is like the phone number of a department: you call one number
  and whoever is on duty answers. This script changes existing services.

WHEN TO USE
  - A setting must change.

USAGE
  Linux/macOS   ./update-service.sh --name VALUE [OPTIONS]
  Windows       update-service.bat --name VALUE [OPTIONS]
  PowerShell    .\update-service.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Service name

OPTIONAL ARGUMENTS
  --type VALUE          New Service type
  --pod-selector VALUE  Replace the pod selector with these labels,
                        KEY=VALUE (repeatable)
  --external-traffic-policy VALUE
                        How external traffic is routed to nodes
  --label VALUE         Label as KEY=VALUE (repeatable)
  --annotation VALUE    Annotation as KEY=VALUE (repeatable)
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
    ./update-service.sh --namespace demo --name grocery-api --label tier=backend --dry-run
    ./update-service.sh --namespace demo --name grocery-api --pod-selector app=grocery-api --pod-selector version=v2
    ./update-service.sh --namespace demo --name grocery-api --type NodePort --dry-run
  Windows
    update-service.bat --namespace demo --name grocery-api --label tier=backend --dry-run
    update-service.bat --namespace demo --name grocery-api --pod-selector app=grocery-api --pod-selector version=v2
    update-service.bat --namespace demo --name grocery-api --type NodePort --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl patch service <name> --type=merge --patch-file=<tmp>/service-patch.yaml (adds
  --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.
  Changing the selector moves the traffic to other pods at once.
  To change ports, apply a manifest (apply-deployment --file) or recreate
  the Service; Helm-managed Services should be changed through their chart.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  patch service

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
  get-service-status, get-service-selectors, create-clusterip-service,
  delete-service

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
  https://kubernetes.io/docs/concepts/services-networking/service/
  https://kubernetes.io/docs/concepts/services-networking/endpoint-slices/
  https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/
============================================================
'@
Initialize-Tk @{ Name = 'update-service'; Purpose = 'Change the type, pod selector, labels or annotations of a Service.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Service name'
Add-TkArg 'type' 'value' '' 'enum:ClusterIP,NodePort,LoadBalancer' 0 'New Service type'
Add-TkArg 'pod-selector' 'multi' '' 'kv' 0 'Replace the pod selector with these labels, KEY=VALUE (repeatable)'
Add-TkArg 'external-traffic-policy' 'value' '' 'enum:Cluster,Local' 0 'How external traffic is routed to nodes'
Add-TkArg 'label' 'multi' '' 'kv' 0 'Label as KEY=VALUE (repeatable)'
Add-TkArg 'annotation' 'multi' '' 'kv' 0 'Annotation as KEY=VALUE (repeatable)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_service_patch = (@'
metadata:                                           #?label|annotation
  labels:                                           #?label
    %{k}: %{v|q}                                    #*label
  annotations:                                      #?annotation
    %{k}: %{v|q}                                    #*annotation
spec:                                               #?type|pod-selector|external-traffic-policy
  type: %{type}                                     #?type
  externalTrafficPolicy: %{external-traffic-policy} #?external-traffic-policy
  selector:                                         #?pod-selector
    %{k}: %{v|q}                                    #*pod-selector
'@) -replace "`r", ''

function Invoke-Main {
    if ((-not $Opt['type']) -and (-not $Opt['pod-selector']) -and (-not $Opt['external-traffic-policy']) -and (-not $Opt['label']) -and (-not $Opt['annotation'])) {
        Invoke-TkFail @('2', 'Nothing to change. Give at least one of --type, --pod-selector, --external-traffic-policy, --label, --annotation.')
    }
    if ("$($Opt['type'])" -ceq 'LoadBalancer') {
        Invoke-TkWarn @('On a cloud cluster a LoadBalancer Service creates a load balancer and usually a public IP address, which cost money.')
    }
    Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/service-patch.yaml", $Tpl_service_patch)
    Invoke-TkMutate @("Update service/$($Opt['name'])", 'patch', 'service', "$($Opt['name'])", '--type=merge', "--patch-file=$(Get-TkVal 'TMP')/service-patch.yaml")
}

Start-Tk { Invoke-Main }
