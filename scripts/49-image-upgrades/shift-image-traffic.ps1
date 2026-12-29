# =============================================================================
# shift-image-traffic.ps1 - Move the requests to the new version step by step (step 3 of an upgrade), watch its health after every step, and go back by itself when it is unhealthy.
#
# Category  : 49-image-upgrades (Image List and Upgrades)
# Operation : CHANGE (modifies resources)
# Help      : .\shift-image-traffic.ps1 --help   (or shift-image-traffic.bat /?)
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
  shift-image-traffic  (version 1.0.0, category 49-image-upgrades)

PURPOSE
  Move the requests to the new version step by step (step 3 of an upgrade),
  watch its health after every step, and go back by itself when it is
  unhealthy.

SIMPLE EXPLANATION
  First one of ten customers goes to the new checkout lane, then half of
  them, then all. After every change the manager watches the lane for a
  moment. At the first sign of trouble everybody is sent back to the old
  lane, which never closed.

WHEN TO USE
  - After test-image-candidate passed.
  - upgrade-image runs it by itself as its third step.

USAGE
  Linux/macOS   ./shift-image-traffic.sh --name VALUE [OPTIONS]
  Windows       shift-image-traffic.bat --name VALUE [OPTIONS]
  PowerShell    .\shift-image-traffic.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Service to work on: the name of its entry in the
                        image list (also the name of its Helm release,
                        Deployment and Service)

OPTIONAL ARGUMENTS
  --steps VALUE         Shares to walk through, for example 10,50,100
                        (default: the steps of the entry in the image list)
  --pause VALUE         Seconds to watch the new version after every step
                        before the next one [default: 30]
  --max-error-rate VALUE
                        Highest share of failed requests (HTTP 5xx, in
                        percent, measured by Prometheus) that still counts
                        as healthy; off skips this check [default: 5]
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
    ./shift-image-traffic.sh --name java-api-server --dry-run
    ./shift-image-traffic.sh --name java-api-server
    ./shift-image-traffic.sh --name java-api-server --steps 5,25,50,100 --pause 60
    ./shift-image-traffic.sh --name java-web-client --steps 100 --max-error-rate off
  Windows
    shift-image-traffic.bat --name java-api-server --dry-run
    shift-image-traffic.bat --name java-api-server
    shift-image-traffic.bat --name java-api-server --steps 5,25,50,100 --pause 60
    shift-image-traffic.bat --name java-web-client --steps 100 --max-error-rate off

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  The image list (config/images.yaml or --image-list) is read; no tool is started for that.
  For every step:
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
  kubectl get pods --selector=app.kubernetes.io/instance=<name>-candidate -o go-template=<restarts>
  Prometheus query (PROMETHEUS_URL, or the service proxy of the monitoring namespace): share of HTTP
  5xx answers of <name>-candidate in the last minute (istio_requests_total); skipped with
  --max-error-rate off
  At the first problem: the same route commands with 0% for the new lane, and:
  kubectl delete virtualservices.networking.istio.io
  --selector=tk.toolkit/image-upgrade=route,app.kubernetes.io/name=<name> --ignore-not-found   (at
  0%: the route written for the upgrade)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: None. When the new version turns out unhealthy, the
  requests that reached it in that step may have failed; everything else
  stays on the current version.
  Administrator permissions: not required.
  After every step the script waits (--pause) and then checks: every pod of
  the new version Ready, no container restarted, and - when Prometheus
  answers - at most --max-error-rate percent of failed requests (HTTP 5xx)
  in the last minute.
  A check that could not be made is printed as 'not checked'. It is never
  counted as passed and it does not stop the step.
  At the first problem every route goes back to 0% for the new version and
  the script ends with exit code 15. The new version keeps running without
  requests so that you can look at it.
  The new lane is not autoscaled: it keeps the pods it started with. An
  autoscaler of the main lane keeps working and makes the main lane smaller
  while it gets fewer requests - check-image-upgrade-prerequisites warns
  about that and names the way to hold its size.
  Steps like 10,50,100 are a canary: a small share first. A single step 100
  is a blue-green switch.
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
  Tested with the Kubernetes API of a simulated cluster (the route objects
  really change). The effect on live traffic was not tested with a real
  Istio mesh - see TEST-RESULTS.md.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  Like set-image-traffic, and read deployments and pods. For the share of
  failed requests: read access to Prometheus (PROMETHEUS_URL, or the service
  proxy in the monitoring namespace).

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
  test-image-candidate, set-image-traffic, promote-image-upgrade,
  rollback-image-upgrade, get-image-upgrade-status, upgrade-image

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
Initialize-Tk @{ Name = 'shift-image-traffic'; Purpose = 'Move the requests to the new version step by step (step 3 of an upgrade), watch its health after every step, and go back by itself when it is unhealthy.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Service to work on: the name of its entry in the image list (also the name of its Helm release, Deployment and Service)'
Add-TkArg 'steps' 'value' '' 'str' 0 'Shares to walk through, for example 10,50,100 (default: the steps of the entry in the image list)'
Add-TkArg 'pause' 'value' '30' 'int' 0 'Seconds to watch the new version after every step before the next one'
Add-TkArg 'max-error-rate' 'value' '5' 'str' 0 'Highest share of failed requests (HTTP 5xx, in percent, measured by Prometheus) that still counts as healthy; off skips this check'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace of the service (default: the namespace of its entry in the image list)'
Add-TkArg 'image-list' 'value' '' 'file' 0 'Image list to use (default: IMAGE_LIST_FILE of the profile, else config/images.yaml)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkImagesUse @("$($Opt['name'])")
    if (-not $Opt['steps']) {
        $Opt['steps'] = Get-TkValue @('fn', 'tk_images_get', "$($Opt['name'])", 'steps')
    }
    Invoke-TkLaneRollout @("$($Opt['name'])", "$($Opt['steps'])", "$($Opt['pause'])")
}

Start-Tk { Invoke-Main }
