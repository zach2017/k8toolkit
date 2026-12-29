# =============================================================================
# upgrade-image.ps1 - Upgrade one service to a new image version in one command - new version next to the old one, tests, requests moved with Istio, made permanent - and back by itself when a check fails.
#
# Category  : 49-image-upgrades (Image List and Upgrades)
# Operation : CHANGE (modifies resources)
# Help      : .\upgrade-image.ps1 --help   (or upgrade-image.bat /?)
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
  upgrade-image  (version 1.0.0, category 49-image-upgrades)

PURPOSE
  Upgrade one service to a new image version in one command - new version
  next to the old one, tests, requests moved with Istio, made permanent -
  and back by itself when a check fails.

SIMPLE EXPLANATION
  The store wants new till software. It does not switch every till at once.
  It opens one extra lane with the new software, lets a staff member try it,
  then sends one of ten customers there, then half, then all - and watches.
  If anything looks wrong, everybody goes back to the old lane, which never
  closed. Only when the new lane has proven itself are the other tills
  updated and the extra lane closed.

WHEN TO USE
  - A new image version of a service must go live without downtime.
  - The image list says another version than the cluster runs
    (compare-images): run it without --tag to roll out what the list says.
  - You want one command that tests, moves the requests and can undo itself.

USAGE
  Linux/macOS   ./upgrade-image.sh --name VALUE [OPTIONS]
  Windows       upgrade-image.bat --name VALUE [OPTIONS]
  PowerShell    .\upgrade-image.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Service to work on: the name of its entry in the
                        image list (also the name of its Helm release,
                        Deployment and Service)

OPTIONAL ARGUMENTS
  --tag VALUE           New version (image tag). Default: the version
                        written in the image list (roll out what the list
                        says)
  --steps VALUE         Shares of requests for the new version, for example
                        10,50,100 (default: the steps of the entry in the
                        image list)
  --pause VALUE         Seconds to watch the new version after every step
                        before the next one [default: 30]
  --replicas VALUE      Pods for the new version (default: as many as the
                        current version wants, at least 2)
  --max-error-rate VALUE
                        Highest share of failed requests (HTTP 5xx, in
                        percent, measured by Prometheus) that still counts
                        as healthy; off skips this check [default: 5]
  --drain-seconds VALUE Seconds to wait before the lane without requests is
                        removed, so that requests on their way can finish
                        [default: 20]
  --from-pod VALUE      Test pod that sends the test requests
                        (deploy-curl-test-pod; inside a mesh:
                        deploy-mesh-test-pod and --from-pod tk-mesh-test)
                        [default: profile TEST_POD_NAME]
  --max-time VALUE      Seconds to wait for an answer to a test request
                        [default: 10]
  --skip-http-tests     Send no test requests from a test pod; only look at
                        the pods (use it when no test pod can reach the
                        service)
  --hold                Stop when all requests go to the new version and
                        keep the old version running, so that going back
                        takes seconds. Finish later with
                        promote-image-upgrade
  --keep-on-failure     When a check fails, leave the new version running
                        without requests so that you can look at it
  --namespace VALUE     Namespace of the service (default: the namespace of
                        its entry in the image list)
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
    ./upgrade-image.sh --name java-api-server --tag 1.0.1 --dry-run
    ./upgrade-image.sh --name java-api-server --tag 1.0.1
    ./upgrade-image.sh --name java-api-server --tag 1.0.1 --steps 5,25,50,100 --pause 60
    ./upgrade-image.sh --name java-web-client --tag 1.0.1 --from-pod tk-mesh-test --hold
    ./upgrade-image.sh --name java-mtls-server --tag 1.0.1
    ./upgrade-image.sh --name java-api-server
  Windows
    upgrade-image.bat --name java-api-server --tag 1.0.1 --dry-run
    upgrade-image.bat --name java-api-server --tag 1.0.1
    upgrade-image.bat --name java-api-server --tag 1.0.1 --steps 5,25,50,100 --pause 60
    upgrade-image.bat --name java-web-client --tag 1.0.1 --from-pod tk-mesh-test --hold
    upgrade-image.bat --name java-mtls-server --tag 1.0.1
    upgrade-image.bat --name java-api-server

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  toolkit script: check-image-upgrade-prerequisites --name <name> --namespace <ns> --from-pod
  <from-pod> [--image-list=<image-list>] [--skip-http-tests]
  toolkit script: start-image-upgrade --name <name> --tag <tag> --namespace <ns>
  [--replicas=<replicas>] [--timeout=<timeout>] [--image-list=<image-list>]
  toolkit script: test-image-candidate --name <name> --namespace <ns> --from-pod <from-pod>
  --max-time <max-time> [--image-list=<image-list>] [--skip-http-tests]
  toolkit script: rollback-image-upgrade --name <name> --namespace <ns> --drain-seconds 0
  [--image-list=<image-list>]
  toolkit script: shift-image-traffic --name <name> --steps <steps> --pause <pause> --max-error-rate
  <max-error-rate> --namespace <ns> [--image-list=<image-list>]
  toolkit script: rollback-image-upgrade --name <name> --namespace <ns> --drain-seconds
  <drain-seconds> [--image-list=<image-list>]
  toolkit script: promote-image-upgrade --name <name> --namespace <ns> --max-error-rate
  <max-error-rate> --drain-seconds <drain-seconds> [--timeout=<timeout>] [--image-list=<image-list>]

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: None for services with strategy route: the current
  version serves until the new one has proven itself. Strategy rolling: none
  with two or more pods.
  Administrator permissions: not required.
  What happens (strategy route): check-image-upgrade-prerequisites, then (1)
  start-image-upgrade, (2) test-image-candidate, (3) shift-image-traffic,
  (4) promote-image-upgrade. Each of them is a script of its own that you
  can also run by hand.
  Going back by itself: when a test fails or the new version turns unhealthy
  while requests are moved, every request goes back to the current version,
  the new version is removed and the script ends with an error (15 for a
  failed check). --keep-on-failure keeps the new version, without requests,
  for a look.
  Autoscalers: the new version is not autoscaled during the upgrade, and an
  autoscaler of the current version makes it smaller while it gets fewer
  requests. The check at the start warns; hold the size with
  pause-scaled-object (afterwards resume-scaled-object) or a higher minimum
  (update-hpa).
  High availability: the new version starts with as many pods as the current
  one, at least two, spread over the nodes; no pod of the current version
  stops before the new one has taken over; a PodDisruptionBudget protects
  both.
  --hold stops with all requests on the new version and the old version
  still running: the upgrade is live, and going back takes seconds. Finish
  with promote-image-upgrade.
  Strategy rolling (services without HTTP requests to move): Kubernetes
  replaces the pods one by one and Helm puts the old version back when the
  new pods do not become Ready.
  The image must be reachable for the cluster before you start: on Kind run
  load-java-image-kind; with a registry run push-java-docker-image.
  The weights are changed in the cluster. A tool that keeps VirtualServices
  equal to a repository (Argo CD, Flux) puts them back by itself: pause its
  sync for these routes during an upgrade.
  When the script is interrupted (Ctrl+C, lost connection), nothing is
  undone by itself. get-image-upgrade-status shows where it stopped;
  rollback-image-upgrade puts everything back.
  Platform components are not upgraded here: list-images names the script
  for each of them (for example upgrade-keycloak).
  --dry-run: the checks run, Helm renders the new lane and the API server
  checks it; the later steps are shown as a clearly marked preview, because
  a dry run does not create the new version they would work on.
  Tested with the Kubernetes API of a simulated cluster (the route objects
  really change). The effect on live traffic was not tested with a real
  Istio mesh - see TEST-RESULTS.md.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  Everything the single steps need: install, upgrade and uninstall Helm
  releases in the namespace; read deployments, pods, services; run a command
  in the test pod; read VirtualServices in all namespaces and patch those
  that route to the service.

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
  rollback-image-upgrade, get-image-upgrade-status, list-images,
  compare-images, check-image-upgrade-prerequisites, start-image-upgrade,
  test-image-candidate, shift-image-traffic, promote-image-upgrade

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
Initialize-Tk @{ Name = 'upgrade-image'; Purpose = 'Upgrade one service to a new image version in one command - new version next to the old one, tests, requests moved with Istio, made permanent - and back by itself when a check fails.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Service to work on: the name of its entry in the image list (also the name of its Helm release, Deployment and Service)'
Add-TkArg 'tag' 'value' '' 'name' 0 'New version (image tag). Default: the version written in the image list (roll out what the list says)'
Add-TkArg 'steps' 'value' '' 'str' 0 'Shares of requests for the new version, for example 10,50,100 (default: the steps of the entry in the image list)'
Add-TkArg 'pause' 'value' '30' 'int' 0 'Seconds to watch the new version after every step before the next one'
Add-TkArg 'replicas' 'value' '' 'posint' 0 'Pods for the new version (default: as many as the current version wants, at least 2)'
Add-TkArg 'max-error-rate' 'value' '5' 'str' 0 'Highest share of failed requests (HTTP 5xx, in percent, measured by Prometheus) that still counts as healthy; off skips this check'
Add-TkArg 'drain-seconds' 'value' '20' 'int' 0 'Seconds to wait before the lane without requests is removed, so that requests on their way can finish'
Add-TkArg 'from-pod' 'value' '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod that sends the test requests (deploy-curl-test-pod; inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test)'
Add-TkArg 'max-time' 'value' '10' 'posint' 0 'Seconds to wait for an answer to a test request'
Add-TkArg 'skip-http-tests' 'flag' '' '' 0 'Send no test requests from a test pod; only look at the pods (use it when no test pod can reach the service)'
Add-TkArg 'hold' 'flag' '' '' 0 'Stop when all requests go to the new version and keep the old version running, so that going back takes seconds. Finish later with promote-image-upgrade'
Add-TkArg 'keep-on-failure' 'flag' '' '' 0 'When a check fails, leave the new version running without requests so that you can look at it'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace of the service (default: the namespace of its entry in the image list)'
Add-TkArg 'image-list' 'value' '' 'file' 0 'Image list to use (default: IMAGE_LIST_FILE of the profile, else config/images.yaml)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkImagesUse @("$($Opt['name'])")
    $Opt['listed'] = Get-TkValue @('fn', 'tk_images_get', "$($Opt['name'])", 'current')
    if (-not $Opt['tag']) { $Opt['tag'] = "$($Opt['listed'])" }
    if ("$($Opt['tag'])" -ceq 'latest') {
        Invoke-TkFail @('2', 'The tag ''latest'' is not a version. Give a fixed tag such as 1.0.1, so that you always know which build is running.')
    }
    $Opt['strategy'] = Get-TkValue @('fn', 'tk_images_get', "$($Opt['name'])", 'strategy')
    $Opt['cur'] = Get-TkValue @('fn', 'tk_lane_tag', "$($Opt['name'])", 'current')
    if (-not $Opt['cur']) {
        Invoke-TkFail @('6', "$($Opt['name']) is not deployed in namespace $(Get-TkVal 'NS'). An upgrade needs a running version: deploy the service first.")
    }
    if ((Test-TkOk @('fn', 'tk_lane_exists', "$($Opt['name'])"))) {
        Invoke-TkFail @('17', "An upgrade of $($Opt['name']) is in progress already. Look at it with get-image-upgrade-status, finish it with promote-image-upgrade or undo it with rollback-image-upgrade.")
    }
    if ("$($Opt['cur'])" -ceq "$($Opt['tag'])") {
        Invoke-TkNote @("$($Opt['name']) runs version $($Opt['tag']) already. Nothing to roll out.")
        Invoke-TkImagesSet @("$($Opt['name'])", 'current', "$($Opt['tag'])")
    } elseif ("$($Opt['strategy'])" -ceq 'rolling') {
        Invoke-TkNote @("Upgrade $($Opt['name']): version $($Opt['cur']) -> $($Opt['tag']), strategy rolling (the pods are replaced one by one).")
        Invoke-TkLanePromote @("$($Opt['name'])", "$($Opt['tag'])")
        if (-not $Opt['dry-run']) {
            Invoke-TkImagesSet @("$($Opt['name'])", 'previous', "$($Opt['cur'])")
            Invoke-TkImagesSet @("$($Opt['name'])", 'current', "$($Opt['tag'])")
            Invoke-TkNote @("Done: $($Opt['name']) runs version $($Opt['tag']). To return to $($Opt['cur']): rollback-image-upgrade --name $($Opt['name'])")
        }
    } else {
        $Opt['liststeps'] = Get-TkValue @('fn', 'tk_images_get', "$($Opt['name'])", 'steps')
        if (-not $Opt['steps']) { $Opt['steps'] = "$($Opt['liststeps'])" }
        Invoke-TkNote @("Upgrade $($Opt['name']): version $($Opt['cur']) -> $($Opt['tag']), strategy route, steps $($Opt['steps'])%")
        Invoke-TkNote @('=== Before the start: can it be upgraded? ===')
        $a = @('check-image-upgrade-prerequisites', '--name', "$($Opt['name'])", '--namespace', "$(Get-TkVal 'NS')", '--from-pod', "$($Opt['from-pod'])")
        if ($Opt['image-list']) { $a += "--image-list=$($Opt['image-list'])" }
        if ($Opt['skip-http-tests']) { $a += '--skip-http-tests' }
        Invoke-TkCall $a
        Invoke-TkNote @('=== Step 1 of 4: start the new version next to the current one ===')
        $a = @('start-image-upgrade', '--name', "$($Opt['name'])", '--tag', "$($Opt['tag'])", '--namespace', "$(Get-TkVal 'NS')")
        if ($Opt['replicas']) { $a += "--replicas=$($Opt['replicas'])" }
        if ($Opt['timeout']) { $a += "--timeout=$($Opt['timeout'])" }
        if ($Opt['image-list']) { $a += "--image-list=$($Opt['image-list'])" }
        Invoke-TkCall $a
        if ($Opt['dry-run']) {
            Invoke-TkNote @('PREVIEW ONLY for the steps that follow (they need the new version to exist, and a dry run does not create it):')
            Invoke-TkNote @("  Step 2: test-image-candidate - pods Ready, no restarts, health and smoke request to $($Opt['name'])-candidate")
            Invoke-TkNote @("  Step 3: shift-image-traffic - $($Opt['steps'])% of the requests, $($Opt['pause']) second(s) of watching after every step, back to 0% at the first problem")
            if ($Opt['hold']) {
                Invoke-TkNote @('  Step 4: none (--hold). The old version would keep running until promote-image-upgrade.')
            } else {
                Invoke-TkNote @("  Step 4: promote-image-upgrade - main release to $($Opt['tag']), extra lane removed, image list updated")
            }
        } else {
            Invoke-TkNote @('=== Step 2 of 4: test the new version before it gets requests ===')
            $a = @('test-image-candidate', '--name', "$($Opt['name'])", '--namespace', "$(Get-TkVal 'NS')", '--from-pod', "$($Opt['from-pod'])", '--max-time', "$($Opt['max-time'])")
            if ($Opt['image-list']) { $a += "--image-list=$($Opt['image-list'])" }
            if ($Opt['skip-http-tests']) { $a += '--skip-http-tests' }
            Invoke-TkTrycall $a
            if ("$($global:TkS.Rc)" -cne '0') {
                $Opt['code'] = "$($global:TkS.Rc)"
                if ($Opt['keep-on-failure']) {
                    Invoke-TkNote @("The new version of $($Opt['name']) did not pass its tests (exit code $($Opt['code'])). It was left running WITHOUT requests (--keep-on-failure). Remove it with rollback-image-upgrade --name $($Opt['name'])")
                } else {
                    Invoke-TkNote @("The new version of $($Opt['name']) did not pass its tests (exit code $($Opt['code'])). No request ever reached it. It is removed now.")
                    $a = @('rollback-image-upgrade', '--name', "$($Opt['name'])", '--namespace', "$(Get-TkVal 'NS')", '--drain-seconds', '0')
                    if ($Opt['image-list']) { $a += "--image-list=$($Opt['image-list'])" }
                    Invoke-TkTrycall $a
                }
                Invoke-TkFail @('15', "The upgrade of $($Opt['name']) to $($Opt['tag']) was stopped: the new version did not pass its tests. Users kept version $($Opt['cur']) the whole time.")
            }
            Invoke-TkNote @('=== Step 3 of 4: move the requests to the new version ===')
            $a = @('shift-image-traffic', '--name', "$($Opt['name'])", '--steps', "$($Opt['steps'])", '--pause', "$($Opt['pause'])", '--max-error-rate', "$($Opt['max-error-rate'])", '--namespace', "$(Get-TkVal 'NS')")
            if ($Opt['image-list']) { $a += "--image-list=$($Opt['image-list'])" }
            Invoke-TkTrycall $a
            if ("$($global:TkS.Rc)" -cne '0') {
                $Opt['code'] = "$($global:TkS.Rc)"
                if ($Opt['keep-on-failure']) {
                    Invoke-TkNote @("The new version of $($Opt['name']) was left running WITHOUT requests (--keep-on-failure). Remove it with rollback-image-upgrade --name $($Opt['name'])")
                } else {
                    $a = @('rollback-image-upgrade', '--name', "$($Opt['name'])", '--namespace', "$(Get-TkVal 'NS')", '--drain-seconds', "$($Opt['drain-seconds'])")
                    if ($Opt['image-list']) { $a += "--image-list=$($Opt['image-list'])" }
                    Invoke-TkTrycall $a
                }
                Invoke-TkFail @("$($Opt['code'])", "The upgrade of $($Opt['name']) to $($Opt['tag']) was stopped while the requests were moved (exit code $($Opt['code'])). Every request goes to version $($Opt['cur']) again.")
            }
            if ($Opt['hold']) {
                Invoke-TkNote @('=== Step 4 of 4: not done (--hold) ===')
                Invoke-TkNote @("All requests for $($Opt['name']) go to the new version $($Opt['tag']). The old version $($Opt['cur']) is still running and gets no requests.")
                Invoke-TkNote @("Go back in seconds: rollback-image-upgrade --name $($Opt['name'])     Make it permanent: promote-image-upgrade --name $($Opt['name'])")
            } else {
                Invoke-TkNote @('=== Step 4 of 4: make the new version the current one ===')
                $a = @('promote-image-upgrade', '--name', "$($Opt['name'])", '--namespace', "$(Get-TkVal 'NS')", '--max-error-rate', "$($Opt['max-error-rate'])", '--drain-seconds', "$($Opt['drain-seconds'])")
                if ($Opt['timeout']) { $a += "--timeout=$($Opt['timeout'])" }
                if ($Opt['image-list']) { $a += "--image-list=$($Opt['image-list'])" }
                Invoke-TkCall $a
            }
        }
    }
}

Start-Tk { Invoke-Main }
