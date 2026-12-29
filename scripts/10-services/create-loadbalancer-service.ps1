# =============================================================================
# create-loadbalancer-service.ps1 - Create or update a LoadBalancer Service for a set of pods.
#
# Category  : 10-services (Services)
# Operation : CHANGE (modifies resources)
# Help      : .\create-loadbalancer-service.ps1 --help   (or create-loadbalancer-service.bat /?)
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
  create-loadbalancer-service  (version 1.0.0, category 10-services)

PURPOSE
  Create or update a LoadBalancer Service for a set of pods.

SIMPLE EXPLANATION
  A LoadBalancer Service asks the platform for an external address. On AKS
  this creates an Azure load balancer; on Kind it needs cloud-provider-kind;
  on bare metal it needs MetalLB or similar. It is like renting a
  street-front entrance with its own address.

WHEN TO USE
  - You need a new service.

USAGE
  Linux/macOS   ./create-loadbalancer-service.sh --name VALUE --port VALUE [OPTIONS]
  Windows       create-loadbalancer-service.bat --name VALUE --port VALUE [OPTIONS]
  PowerShell    .\create-loadbalancer-service.ps1 --name VALUE --port VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Service name
  --port VALUE          Port the Service listens on

OPTIONAL ARGUMENTS
  --target-port VALUE   Port of the pods that receives the traffic (default:
                        --port)
  --port-name VALUE     Name of the port. Istio reads the protocol from it:
                        http, http2, https, grpc, tcp, tls [default: http]
  --protocol VALUE      Network protocol [default: TCP]
  --pod-selector VALUE  Label the target pods carry, as KEY=VALUE (default:
                        app.kubernetes.io/name=NAME) (repeatable)
  --label VALUE         Label as KEY=VALUE (repeatable)
  --annotation VALUE    Annotation as KEY=VALUE (repeatable)
  --internal            Ask Azure for an internal (private) load balancer
  --source-range VALUE  Only allow clients from this CIDR, for example
                        203.0.113.0/24 (repeatable)
  --external-traffic-policy VALUE
                        How external traffic is routed to nodes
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
    ./create-loadbalancer-service.sh --namespace demo --name grocery-api --port 80 --target-port 8080
    ./create-loadbalancer-service.sh --namespace demo --name grocery-api --port 80 --target-port 8080 --pod-selector app=grocery-api --dry-run
  Windows
    create-loadbalancer-service.bat --namespace demo --name grocery-api --port 80 --target-port 8080
    create-loadbalancer-service.bat --namespace demo --name grocery-api --port 80 --target-port 8080 --pod-selector app=grocery-api --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <generated manifest: Service>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Running it again updates the Service (kubectl apply).
  The port name matters with Istio: use http for plain HTTP, grpc for gRPC,
  tcp for anything else.
  The default selector app.kubernetes.io/name=NAME matches Deployments made
  by create-deployment and by the toolkit's Helm charts.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch service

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
  get-service-status, get-service-endpoints, create-deployment,
  delete-service, check-service-connectivity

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
Initialize-Tk @{ Name = 'create-loadbalancer-service'; Purpose = 'Create or update a LoadBalancer Service for a set of pods.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Service name'
Add-TkArg 'port' 'value' '' 'port' 1 'Port the Service listens on'
Add-TkArg 'target-port' 'value' '' 'port' 0 'Port of the pods that receives the traffic (default: --port)'
Add-TkArg 'port-name' 'value' 'http' 'k8sname' 0 'Name of the port. Istio reads the protocol from it: http, http2, https, grpc, tcp, tls'
Add-TkArg 'protocol' 'value' 'TCP' 'enum:TCP,UDP,SCTP' 0 'Network protocol'
Add-TkArg 'pod-selector' 'multi' '' 'kv' 0 'Label the target pods carry, as KEY=VALUE (default: app.kubernetes.io/name=NAME)'
Add-TkArg 'label' 'multi' '' 'kv' 0 'Label as KEY=VALUE (repeatable)'
Add-TkArg 'annotation' 'multi' '' 'kv' 0 'Annotation as KEY=VALUE (repeatable)'
Add-TkArg 'internal' 'flag' '' '' 0 'Ask Azure for an internal (private) load balancer'
Add-TkArg 'source-range' 'multi' '' 'str' 0 'Only allow clients from this CIDR, for example 203.0.113.0/24 (repeatable)'
Add-TkArg 'external-traffic-policy' 'value' '' 'enum:Cluster,Local' 0 'How external traffic is routed to nodes'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_service_manifest = (@'
apiVersion: v1
kind: Service
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/name: %{name}
    app.kubernetes.io/managed-by: k8s-platform-toolkit
    %{k}: %{v|q}                                    #*label
  annotations:                                      #?annotation|internal
    %{k}: %{v|q}                                    #*annotation
    service.beta.kubernetes.io/azure-load-balancer-internal: "true"   #?internal
spec:
  type: %{svc-type}
  clusterIP: None                                   #?headless
  publishNotReadyAddresses: true                    #?publish-not-ready
  externalTrafficPolicy: %{external-traffic-policy} #?external-traffic-policy
  loadBalancerSourceRanges:                         #?source-range
    - %{item|q}                                     #*source-range
  selector:
    %{k}: %{v|q}                                    #*pod-selector
  ports:
    - name: %{port-name}
      port: %{port|int}
      targetPort: %{target-port|int}
      protocol: %{protocol}
      nodePort: %{node-port|int}                    #?node-port
'@) -replace "`r", ''

function Invoke-Main {
    if (-not $Opt['target-port']) { $Opt['target-port'] = "$($Opt['port'])" }
    if (-not $Opt['pod-selector']) { $Opt['pod-selector'] = "app.kubernetes.io/name=$($Opt['name'])" }
    $Opt['svc-type'] = 'LoadBalancer'
    Invoke-TkWarn @('On a cloud cluster this creates a load balancer and (unless --internal) a public IP address. Both can cost money and expose the Service to the internet.')
    Invoke-TkApply @($Tpl_service_manifest)
}

Start-Tk { Invoke-Main }
