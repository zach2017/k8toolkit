# =============================================================================
# set-image-traffic.ps1 - Send a share of the requests for a service to its new version and the rest to the current one - on every Istio route to the service.
#
# Category  : 49-image-upgrades (Image List and Upgrades)
# Operation : CHANGE (modifies resources)
# Help      : .\set-image-traffic.ps1 --help   (or set-image-traffic.bat /?)
#
# Generated from registry/49-image-upgrades.yaml by tools/generate.py.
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
  set-image-traffic  (version 1.0.0, category 49-image-upgrades)

PURPOSE
  Send a share of the requests for a service to its new version and the rest
  to the current one - on every Istio route to the service.

SIMPLE EXPLANATION
  The person at the entrance sends, say, one of every ten customers to the
  new checkout lane and the others to the old one. This script tells that
  person the number.

WHEN TO USE
  - You drive an upgrade by hand and want to choose every share yourself.
  - You want to keep a small share on the new version for a longer time and
    watch it.
  - To put every request back on the current version at once (--percent 0).

USAGE
  Linux/macOS   ./set-image-traffic.sh --name VALUE --percent VALUE [OPTIONS]
  Windows       set-image-traffic.bat --name VALUE --percent VALUE [OPTIONS]
  PowerShell    .\set-image-traffic.ps1 --name VALUE --percent VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Service to work on: the name of its entry in the
                        image list (also the name of its Helm release,
                        Deployment and Service)
  --percent VALUE       Share of the requests for the new version, 0 to 100
                        (0 puts every route back as it was)

OPTIONAL ARGUMENTS
  --force               Send the requests to the main lane even when it has
                        no Ready pod (they fail until it has one)
  --namespace VALUE     Namespace of the service (default: the namespace of
                        its entry in the image list)
  --image-list VALUE    Image list to use (default: IMAGE_LIST_FILE of the
                        profile, else config/images.yaml)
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
    ./set-image-traffic.sh --name java-api-server --percent 10 --dry-run
    ./set-image-traffic.sh --name java-api-server --percent 10
    ./set-image-traffic.sh --name java-api-server --percent 100
    ./set-image-traffic.sh --name java-api-server --percent 0
  Windows
    set-image-traffic.bat --name java-api-server --percent 10 --dry-run
    set-image-traffic.bat --name java-api-server --percent 10
    set-image-traffic.bat --name java-api-server --percent 100
    set-image-traffic.bat --name java-api-server --percent 0

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  The image list (config/images.yaml or --image-list) is read; no tool is started for that.
  kubectl get deployment <name> -o go-template=<wanted and Ready pods, image>
  kubectl get deployment <name>-candidate -o go-template=<wanted and Ready pods, image>
  kubectl get virtualservices.networking.istio.io --all-namespaces -o go-template=<routes to the
  service>
  kubectl get service <name>-candidate -o name
  kubectl get service <name> -o go-template=<ports>   (only when the route for callers inside the
  mesh is written)
  kubectl patch virtualservices.networking.istio.io <route> --namespace=<its namespace> --type=json
  --patch-file=<destinations and weights>   (adds --dry-run=server with --dry-run)
  kubectl apply -f <generated manifest: VirtualService <name>-lanes>   (only when no route inside
  the mesh exists yet)
  kubectl delete virtualservices.networking.istio.io
  --selector=tk.toolkit/image-upgrade=route,app.kubernetes.io/name=<name> --ignore-not-found   (at
  0%: the route written for the upgrade)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: None. Both versions are running; only the share
  changes.
  Administrator permissions: not required.
  Requests are moved on EVERY route to the service: routes at a gateway and
  routes inside the mesh. When no route inside the mesh exists, the toolkit
  writes one (NAME-lanes) and removes it at the end.
  Only plain routes are changed: one destination, no subsets. A route with
  several destinations, subsets or settings per destination is left alone
  and named in a warning; set its weights by hand (create-traffic-split
  shows the form).
  At 0% a route gets its one destination back, written without a weight
  (Istio sends every request to a single destination). If your route said
  'weight: 100' there, that line is gone afterwards; the meaning is the
  same.
  The weights are changed in the cluster. A tool that keeps VirtualServices
  equal to a repository (Argo CD, Flux) puts them back by itself: pause its
  sync for these routes during an upgrade.
  Istio moves requests that pass one of its proxies: the ingress gateway, or
  the sidecar of the calling pod. A caller without a sidecar goes straight
  to the Service and always reaches the current version.
  The share is a share of REQUESTS, not of users: one user can reach both
  versions with two clicks. Services that keep a session in the pod should
  switch in one step (steps: "100" in the image list).
  This script does not look at the health of the new version.
  shift-image-traffic does, and goes back by itself.
  Before requests are sent back to the main lane the script looks at its
  pods. If the main lane has no Ready pod (somebody or an autoscaler scaled
  it to zero) while the new lane has, the script stops with exit code 15 and
  changes nothing: every request would fail. Start the main lane
  (scale-deployment, or its autoscaler), then run the script again.
  --force sends the requests to the main lane anyway. Use it only when the
  new version must not get another request, whatever the cost.
  --dry-run sends every route change to the API server for checking; nothing
  is changed.
  Tested with the Kubernetes API of a simulated cluster (the route objects
  really change). The effect on live traffic was not tested with a real
  Istio mesh - see TEST-RESULTS.md.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  Read deployments and services in the namespace and VirtualServices in all
  namespaces; patch the VirtualServices that route to the service; create
  and delete the VirtualService NAME-lanes in the namespace of the service.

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
  shift-image-traffic, get-image-upgrade-status, promote-image-upgrade,
  rollback-image-upgrade, get-virtual-services, create-traffic-split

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
  docs/46-Image-List-and-Upgrades.md
  https://istio.io/latest/docs/concepts/traffic-management/
  https://istio.io/latest/docs/reference/config/networking/virtual-service/
  https://istio.io/latest/docs/tasks/traffic-management/traffic-shifting/
  https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
============================================================
'@
Initialize-Tk @{ Name = 'set-image-traffic'; Purpose = 'Send a share of the requests for a service to its new version and the rest to the current one - on every Istio route to the service.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Service to work on: the name of its entry in the image list (also the name of its Helm release, Deployment and Service)'
Add-TkArg 'percent' 'value' '' 'int' 1 'Share of the requests for the new version, 0 to 100 (0 puts every route back as it was)'
Add-TkArg 'force' 'flag' '' '' 0 'Send the requests to the main lane even when it has no Ready pod (they fail until it has one)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace of the service (default: the namespace of its entry in the image list)'
Add-TkArg 'image-list' 'value' '' 'file' 0 'Image list to use (default: IMAGE_LIST_FILE of the profile, else config/images.yaml)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkImagesUse @("$($Opt['name'])")
    Invoke-TkLaneWeights @("$($Opt['name'])", "$($Opt['percent'])")
}

Start-Tk { Invoke-Main }
