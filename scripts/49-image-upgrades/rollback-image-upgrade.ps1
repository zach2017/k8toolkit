# =============================================================================
# rollback-image-upgrade.ps1 - Go back to the version before - in seconds while an upgrade is in progress, and by rolling out the previous version again after it was finished.
#
# Category  : 49-image-upgrades (Image List and Upgrades)
# Operation : CHANGE (modifies resources)
# Help      : .\rollback-image-upgrade.ps1 --help   (or rollback-image-upgrade.bat /?)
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
  rollback-image-upgrade  (version 1.0.0, category 49-image-upgrades)

PURPOSE
  Go back to the version before - in seconds while an upgrade is in
  progress, and by rolling out the previous version again after it was
  finished.

SIMPLE EXPLANATION
  Everybody back to the old checkout lane - it never closed, so nobody has
  to wait. If the temporary lane is gone already, going back means opening a
  lane with the previous software once more and moving the customers over.

WHEN TO USE
  - The new version misbehaves while an upgrade is in progress.
  - upgrade-image or shift-image-traffic stopped with an error and you want
    the state from before.
  - A finished upgrade turns out to be a mistake.

USAGE
  Linux/macOS   ./rollback-image-upgrade.sh --name VALUE [OPTIONS]
  Windows       rollback-image-upgrade.bat --name VALUE [OPTIONS]
  PowerShell    .\rollback-image-upgrade.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Service to work on: the name of its entry in the
                        image list (also the name of its Helm release,
                        Deployment and Service)

OPTIONAL ARGUMENTS
  --drain-seconds VALUE Seconds to wait before the lane without requests is
                        removed, so that requests on their way can finish
                        [default: 20]
  --pause VALUE         Seconds to watch the new version after every step
                        before the next one [default: 30]
  --from-pod VALUE      Test pod that sends the test requests
                        (deploy-curl-test-pod; inside a mesh:
                        deploy-mesh-test-pod and --from-pod tk-mesh-test)
                        [default: profile TEST_POD_NAME]
  --skip-http-tests     Send no test requests from a test pod; only look at
                        the pods (use it when no test pod can reach the
                        service)
  --force               Send the requests to the main lane even when it has
                        no Ready pod (they fail until it has one)
  --namespace VALUE     Namespace of the service (default: the namespace of
                        its entry in the image list)
  --image-list VALUE    Image list to use (default: IMAGE_LIST_FILE of the
                        profile, else config/images.yaml)
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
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
    ./rollback-image-upgrade.sh --name java-api-server --dry-run
    ./rollback-image-upgrade.sh --name java-api-server
    ./rollback-image-upgrade.sh --name java-api-server --yes
    ./rollback-image-upgrade.sh --name java-api-server --drain-seconds 0
  Windows
    rollback-image-upgrade.bat --name java-api-server --dry-run
    rollback-image-upgrade.bat --name java-api-server
    rollback-image-upgrade.bat --name java-api-server --yes
    rollback-image-upgrade.bat --name java-api-server --drain-seconds 0

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  The image list (config/images.yaml or --image-list) is read; no tool is started for that.
  kubectl get deployment <name> -o go-template=<wanted and Ready pods, image>
  helm status <name>-candidate --namespace=<ns>
  kubectl get deployment <name>-candidate -o go-template=<wanted and Ready pods, image>
  kubectl get virtualservices.networking.istio.io --all-namespaces -o go-template=<routes to the
  service>
  kubectl patch virtualservices.networking.istio.io <route> --namespace=<its namespace> --type=json
  --patch-file=<destinations and weights>   (adds --dry-run=server with --dry-run)
  kubectl delete virtualservices.networking.istio.io
  --selector=tk.toolkit/image-upgrade=route,app.kubernetes.io/name=<name> --ignore-not-found   (at
  0%: the route written for the upgrade)
  helm uninstall <name>-candidate --namespace=<ns> --wait --timeout=<timeout>s
  After a finished upgrade instead: toolkit script: upgrade-image --name <name> --tag <previous
  version> --steps 100 --pause <pause> --drain-seconds <drain-seconds> --from-pod <from-pod>
  --namespace <ns> [--image-list=<image-list>] [--skip-http-tests]

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: None. While an upgrade is in progress the old version
  is still running and takes all requests at once.
  Administrator permissions: not required.
  WHILE AN UPGRADE IS IN PROGRESS (a lane NAME-candidate exists): every
  route goes back to the current version at once, then the script waits
  --drain-seconds and removes the new-version lane. No confirmation is
  asked, because this is the safe direction. The image list is not touched.
  AFTER promote-image-upgrade: the old version is gone, so it is rolled out
  again: upgrade-image --tag PREVIOUS in one step (new lane, tests, switch,
  tidy up). This changes what users get, so the script asks first (--yes
  answers for you). Afterwards the list has the two versions swapped;
  running the script once more brings the newer version back.
  Safe to run twice: when nothing is left to undo it says so.
  Before requests are sent back to the main lane the script looks at its
  pods. If the main lane has no Ready pod (somebody or an autoscaler scaled
  it to zero) while the new lane has, the script stops with exit code 15 and
  changes nothing: every request would fail. Start the main lane
  (scale-deployment, or its autoscaler), then run the script again.
  --force sends the requests back anyway and removes the new-version lane.
  Use it only when the new version must not get another request, whatever
  the cost.
  Routes that still name a lane that no longer exists (somebody removed it
  by hand, or a script was interrupted) are put back too.
  Database changes are not undone. A new version that changed the database
  must stay able to work with the old one - that is a rule for the
  application, not something a route can fix.
  Tested with the Kubernetes API of a simulated cluster (the route objects
  really change). The effect on live traffic was not tested with a real
  Istio mesh - see TEST-RESULTS.md.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  Like set-image-traffic; uninstall the Helm release NAME-candidate. After a
  finished upgrade: everything upgrade-image needs.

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
  upgrade-image, get-image-upgrade-status, promote-image-upgrade,
  set-image-traffic, compare-images, rollback-helm-release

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
Initialize-Tk @{ Name = 'rollback-image-upgrade'; Purpose = 'Go back to the version before - in seconds while an upgrade is in progress, and by rolling out the previous version again after it was finished.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Service to work on: the name of its entry in the image list (also the name of its Helm release, Deployment and Service)'
Add-TkArg 'drain-seconds' 'value' '20' 'int' 0 'Seconds to wait before the lane without requests is removed, so that requests on their way can finish'
Add-TkArg 'pause' 'value' '30' 'int' 0 'Seconds to watch the new version after every step before the next one'
Add-TkArg 'from-pod' 'value' '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod that sends the test requests (deploy-curl-test-pod; inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test)'
Add-TkArg 'skip-http-tests' 'flag' '' '' 0 'Send no test requests from a test pod; only look at the pods (use it when no test pod can reach the service)'
Add-TkArg 'force' 'flag' '' '' 0 'Send the requests to the main lane even when it has no Ready pod (they fail until it has one)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace of the service (default: the namespace of its entry in the image list)'
Add-TkArg 'image-list' 'value' '' 'file' 0 'Image list to use (default: IMAGE_LIST_FILE of the profile, else config/images.yaml)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkImagesUse @("$($Opt['name'])")
    $Opt['cur'] = Get-TkValue @('fn', 'tk_lane_tag', "$($Opt['name'])", 'current')
    $Opt['share'] = Get-TkValueTry @('fn', 'tk_lane_weight', "$($Opt['name'])")
    if ((Test-TkOk @('fn', 'tk_lane_exists', "$($Opt['name'])"))) {
        Invoke-TkNote @("An upgrade of $($Opt['name']) is in progress. The requests go back to the main lane, which kept version $($Opt['cur']) the whole time.")
        Invoke-TkLaneWeights @("$($Opt['name'])", '0')
        Invoke-TkLaneRemove @("$($Opt['name'])", "$($Opt['drain-seconds'])")
        if (-not $Opt['dry-run']) {
            Invoke-TkNote @("Rolled back: every request for $($Opt['name']) goes to version $($Opt['cur']) again, as before the upgrade. The image list was not changed.")
        }
    } elseif (($Opt['share']) -and ("$($Opt['share'])" -cne '0')) {
        Invoke-TkNote @("There is no new-version lane of $($Opt['name']), but routes still send requests to it (an upgrade was interrupted, or the lane was removed by hand). The routes are put back.")
        Invoke-TkLaneWeights @("$($Opt['name'])", '0')
    } else {
        $Opt['before'] = Get-TkValueTry @('fn', 'tk_images_get', "$($Opt['name'])", 'previous')
        if (-not $Opt['before']) {
            Invoke-TkFail @('6', "Nothing to go back to: no upgrade of $($Opt['name']) is in progress and the image list has no previous version for it. To go to a certain version run upgrade-image --name $($Opt['name']) --tag VERSION.")
        }
        if ("$($Opt['before'])" -ceq "$($Opt['cur'])") {
            Invoke-TkFail @('6', "$($Opt['name']) runs version $($Opt['cur']), which is also the previous version in the image list. Nothing to go back to.")
        }
        Invoke-TkConfirm @("About to return $($Opt['name']) in namespace $(Get-TkVal 'NS') from version $($Opt['cur']) to the previous version $($Opt['before']).")
        Invoke-TkNote @("No upgrade is in progress, so the previous version $($Opt['before']) is rolled out again with the same safe process, in one step.")
        $a = @('upgrade-image', '--name', "$($Opt['name'])", '--tag', "$($Opt['before'])", '--steps', '100', '--pause', "$($Opt['pause'])", '--drain-seconds', "$($Opt['drain-seconds'])", '--from-pod', "$($Opt['from-pod'])", '--namespace', "$(Get-TkVal 'NS')")
        if ($Opt['image-list']) { $a += "--image-list=$($Opt['image-list'])" }
        if ($Opt['skip-http-tests']) { $a += '--skip-http-tests' }
        Invoke-TkCall $a
    }
}

Start-Tk { Invoke-Main }
