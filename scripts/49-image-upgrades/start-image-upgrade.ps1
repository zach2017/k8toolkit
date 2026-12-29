# =============================================================================
# start-image-upgrade.ps1 - Start the new version of a service next to the running one (step 1 of an upgrade) - it gets no requests yet.
#
# Category  : 49-image-upgrades (Image List and Upgrades)
# Operation : CHANGE (modifies resources)
# Help      : .\start-image-upgrade.ps1 --help   (or start-image-upgrade.bat /?)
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
  start-image-upgrade  (version 1.0.0, category 49-image-upgrades)

PURPOSE
  Start the new version of a service next to the running one (step 1 of an
  upgrade) - it gets no requests yet.

SIMPLE EXPLANATION
  The store opens a second checkout lane with the new till software, right
  next to the old lane. No customer is sent there yet: the lane is only
  switched on and staffed.

WHEN TO USE
  - You want to drive an upgrade by hand, step by step.
  - You want to look at a new version inside the cluster before anybody uses
    it.

USAGE
  Linux/macOS   ./start-image-upgrade.sh --name VALUE --tag VALUE [OPTIONS]
  Windows       start-image-upgrade.bat --name VALUE --tag VALUE [OPTIONS]
  PowerShell    .\start-image-upgrade.ps1 --name VALUE --tag VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Service to work on: the name of its entry in the
                        image list (also the name of its Helm release,
                        Deployment and Service)
  --tag VALUE           New version (image tag) to try

OPTIONAL ARGUMENTS
  --replicas VALUE      Pods for the new version (default: as many as the
                        current version wants, at least 2)
  --namespace VALUE     Namespace of the service (default: the namespace of
                        its entry in the image list)
  --no-wait             Return right away instead of waiting for readiness
  --image-list VALUE    Image list to use (default: IMAGE_LIST_FILE of the
                        profile, else config/images.yaml)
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
    ./start-image-upgrade.sh --name java-api-server --tag 1.0.1 --dry-run
    ./start-image-upgrade.sh --name java-api-server --tag 1.0.1
    ./start-image-upgrade.sh --name java-api-server --tag 1.0.1 --replicas 3 --timeout 10m
  Windows
    start-image-upgrade.bat --name java-api-server --tag 1.0.1 --dry-run
    start-image-upgrade.bat --name java-api-server --tag 1.0.1
    start-image-upgrade.bat --name java-api-server --tag 1.0.1 --replicas 3 --timeout 10m

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  The image list (config/images.yaml or --image-list) is read; no tool is started for that.
  helm status <name>-candidate --namespace=<ns>
  kubectl get deployment <name> -o go-template=<chart, labels, service account, wanted pods>
  helm get values <name> --namespace=<ns> -o yaml
  helm upgrade --install <name>-candidate helm/java-application --namespace=<ns> --values=<values of
  the release <name>> --values=<settings of the new lane> --wait --timeout=<timeout>s   (adds
  --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: None. The current version is not touched.
  Administrator permissions: not required.
  Two lanes: the MAIN LANE is the Deployment and Service NAME with the
  version in use; the NEW LANE is NAME-candidate (its own Helm release) with
  the version on trial. The pods of the new lane are not behind the Service
  NAME, so a route nobody changed never reaches them.
  The new lane is a second Helm release NAME-candidate of the same chart. It
  gets every setting of the current release, the image from the image list
  with the new tag, the same service account (so the mesh sees the same
  identity) and at least two pods spread over the nodes.
  The image must be reachable for the cluster: on Kind run
  load-java-image-kind first; with a registry run push-java-docker-image.
  Helm waits until the new pods are Ready (--timeout). When they do not
  become Ready the script ends with an error and the current version keeps
  serving; look with get-image-upgrade-status and remove the lane with
  rollback-image-upgrade.
  Running it again with the same tag is safe. A different tag is refused
  while an upgrade is in progress.
  This step changes the image version only. To change settings as well, use
  the deploy script of the service.
  --dry-run lets Helm render the new lane and the API server check it;
  nothing is created.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  Install a Helm release in the namespace (create deployments, services and
  what else the chart holds); read the current release.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  test-image-candidate, shift-image-traffic, promote-image-upgrade,
  rollback-image-upgrade, upgrade-image, get-image-upgrade-status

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
Initialize-Tk @{ Name = 'start-image-upgrade'; Purpose = 'Start the new version of a service next to the running one (step 1 of an upgrade) - it gets no requests yet.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Service to work on: the name of its entry in the image list (also the name of its Helm release, Deployment and Service)'
Add-TkArg 'tag' 'value' '' 'name' 1 'New version (image tag) to try'
Add-TkArg 'replicas' 'value' '' 'posint' 0 'Pods for the new version (default: as many as the current version wants, at least 2)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace of the service (default: the namespace of its entry in the image list)'
Add-TkArg 'no-wait' 'flag' '' '' 0 'Return right away instead of waiting for readiness'
Add-TkArg 'image-list' 'value' '' 'file' 0 'Image list to use (default: IMAGE_LIST_FILE of the profile, else config/images.yaml)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ("$($Opt['tag'])" -ceq 'latest') {
        Invoke-TkFail @('2', 'The tag ''latest'' is not a version. Give a fixed tag such as 1.0.1, so that you always know which build is running.')
    }
    Invoke-TkImagesUse @("$($Opt['name'])")
    $Opt['strategy'] = Get-TkValue @('fn', 'tk_images_get', "$($Opt['name'])", 'strategy')
    if ("$($Opt['strategy'])" -ceq 'rolling') {
        Invoke-TkFail @('16', "$($Opt['name']) has strategy: rolling in the image list: its pods are replaced one by one, without a second lane. Run upgrade-image --name $($Opt['name']) --tag $($Opt['tag']).")
    }
    $Opt['running'] = Get-TkValueTry @('fn', 'tk_lane_tag', "$($Opt['name'])", 'candidate')
    if (($Opt['running']) -and ("$($Opt['running'])" -cne "$($Opt['tag'])")) {
        Invoke-TkFail @('17', "An upgrade of $($Opt['name']) to version $($Opt['running']) is in progress already. Finish it with promote-image-upgrade or undo it with rollback-image-upgrade before you start another one.")
    }
    Invoke-TkLaneStart @("$($Opt['name'])", "$($Opt['tag'])")
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Next: test-image-candidate --name $($Opt['name'])  then  shift-image-traffic --name $($Opt['name']). Undo at any time: rollback-image-upgrade --name $($Opt['name'])")
    }
}

Start-Tk { Invoke-Main }
