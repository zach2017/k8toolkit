# =============================================================================
# test-image-candidate.ps1 - Test the new version of a service before it gets any requests (step 2 of an upgrade) - pods, restarts, health endpoint and a smoke request.
#
# Category  : 49-image-upgrades (Image List and Upgrades)
# Operation : read-only
# Help      : .\test-image-candidate.ps1 --help   (or test-image-candidate.bat /?)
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
  test-image-candidate  (version 1.0.0, category 49-image-upgrades)

PURPOSE
  Test the new version of a service before it gets any requests (step 2 of
  an upgrade) - pods, restarts, health endpoint and a smoke request.

SIMPLE EXPLANATION
  A staff member takes a basket through the new lane before any customer
  does: does the till start, does it scan, does a receipt come out? Only a
  lane that passes this trial gets customers.

WHEN TO USE
  - After start-image-upgrade, before any request is moved.
  - Again at any time while the new version runs.
  - upgrade-image runs it by itself as its second step.

USAGE
  Linux/macOS   ./test-image-candidate.sh --name VALUE [OPTIONS]
  Windows       test-image-candidate.bat --name VALUE [OPTIONS]
  PowerShell    .\test-image-candidate.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Service to work on: the name of its entry in the
                        image list (also the name of its Helm release,
                        Deployment and Service)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace of the service (default: the namespace of
                        its entry in the image list)
  --from-pod VALUE      Test pod that sends the test requests
                        (deploy-curl-test-pod; inside a mesh:
                        deploy-mesh-test-pod and --from-pod tk-mesh-test)
                        [default: profile TEST_POD_NAME]
  --max-time VALUE      Seconds to wait for an answer to a test request
                        [default: 10]
  --skip-http-tests     Send no test requests from a test pod; only look at
                        the pods (use it when no test pod can reach the
                        service)
  --image-list VALUE    Image list to use (default: IMAGE_LIST_FILE of the
                        profile, else config/images.yaml)
  --fail-on-warning     Return exit code 20 when warnings are found
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text, json, yaml, csv, markdown, html
                        (default: profile value, else text)
  --output-file VALUE   Save the result to this file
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
    ./test-image-candidate.sh --name java-api-server
    ./test-image-candidate.sh --name java-api-server --from-pod tk-mesh-test
    ./test-image-candidate.sh --name java-api-server --skip-http-tests --output json
  Windows
    test-image-candidate.bat --name java-api-server
    test-image-candidate.bat --name java-api-server --from-pod tk-mesh-test
    test-image-candidate.bat --name java-api-server --skip-http-tests --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployment <name>-candidate -o name
  kubectl get pod <from-pod> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The requests go straight to the Service NAME-candidate, from a test pod
  inside the cluster. No user request is involved.
  Health and smoke address come from the entry in the image list (health,
  smoke). The smoke request should be harmless and need no sign-in, for
  example the start page.
  The smoke test compares the HTTP status of the new version with the status
  of the current one for the same request. It does not compare the content.
  With STRICT mutual TLS use a test pod with a sidecar: deploy-mesh-test-pod
  and --from-pod tk-mesh-test.
  Add your own tests here: call this script, then run your checks against
  http://NAME-candidate.NAMESPACE.svc:PORT, and only then move requests.
  Exit code 0: all tests passed. 15: a test failed. 6: the new version or
  the test pod is missing.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  Read deployments and pods; run a command in the test pod (pods/exec).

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

RELATED SCRIPTS
  start-image-upgrade, shift-image-traffic, rollback-image-upgrade,
  deploy-mesh-test-pod, check-java-health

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
Initialize-Tk @{ Name = 'test-image-candidate'; Purpose = 'Test the new version of a service before it gets any requests (step 2 of an upgrade) - pods, restarts, health endpoint and a smoke request.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Service to work on: the name of its entry in the image list (also the name of its Helm release, Deployment and Service)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace of the service (default: the namespace of its entry in the image list)'
Add-TkArg 'from-pod' 'value' '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod that sends the test requests (deploy-curl-test-pod; inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test)'
Add-TkArg 'max-time' 'value' '10' 'posint' 0 'Seconds to wait for an answer to a test request'
Add-TkArg 'skip-http-tests' 'flag' '' '' 0 'Send no test requests from a test pod; only look at the pods (use it when no test pod can reach the service)'
Add-TkArg 'image-list' 'value' '' 'file' 0 'Image list to use (default: IMAGE_LIST_FILE of the profile, else config/images.yaml)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkImagesUse @("$($Opt['name'])")
    $Opt['max-error-rate'] = 'off'
    $Opt['health'] = Get-TkValueTry @('fn', 'tk_images_url', "$($Opt['name'])", 'health', 'candidate')
    $Opt['smoke'] = Get-TkValueTry @('fn', 'tk_images_url', "$($Opt['name'])", 'smoke', 'candidate')
    $Opt['smokenow'] = Get-TkValueTry @('fn', 'tk_images_url', "$($Opt['name'])", 'smoke', 'current')
    $Opt['tag'] = Get-TkValueTry @('fn', 'tk_lane_tag', "$($Opt['name'])", 'candidate')
    Invoke-TkReport @("Test of the new version of $($Opt['name'])")
    Invoke-TkField @('New version', "$($Opt['name'])-candidate in namespace $(Get-TkVal 'NS'), version $($Opt['tag'])")
    Invoke-TkCheck @('The new version is deployed', 'ok', '', '6', "There is no Deployment $($Opt['name'])-candidate in this namespace. Run start-image-upgrade first.", 'start-image-upgrade get-image-upgrade-status', 'kn', 'get', 'deployment', "$($Opt['name'])-candidate", '-o', 'name')
    Invoke-TkCheck @('Every pod is Ready and no container restarted', 'empty', '', '15', 'A version whose pods are not Ready or keep restarting must not get requests. Look at the events and the logs of the pods.', 'get-pod-events get-pod-logs diagnose-crashloop diagnose-image-pull', 'grep', '^PROBLEM', 'fn', 'tk_lane_gate', "$($Opt['name'])")
    if ($Opt['skip-http-tests']) {
        Invoke-TkSkip @('Health request', '--skip-http-tests was given')
        Invoke-TkSkip @('Smoke request', '--skip-http-tests was given')
    } else {
        Invoke-TkCheck @("The test pod $($Opt['from-pod']) is Ready", 'eq', 'True', '6', 'The test requests are sent from a test pod inside the cluster. Create it with deploy-curl-test-pod (inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test), or pass --skip-http-tests.', 'deploy-curl-test-pod deploy-mesh-test-pod', 'tpl', '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}', 'pod', "$($Opt['from-pod'])")
        if ($Opt['health']) {
            Invoke-TkField @('Health request', "$($Opt['health'])")
            Invoke-TkCheck @('Health: the new version says it is ready (200)', 'eq', '200', '15', '000 = no answer (wrong port, or blocked by a network or mesh policy). 503 = the application runs but is not ready.', 'get-pod-logs diagnose-probe-failure', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['health'])", '', "$($Opt['max-time'])")
        } else {
            Invoke-TkSkip @('Health request', 'the entry in the image list has no health address')
        }
        if ($Opt['smoke']) {
            $Opt['want'] = Get-TkValueTry @('fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['smokenow'])", '', "$($Opt['max-time'])")
            Invoke-TkField @('Smoke request', "$($Opt['smoke'])")
            Invoke-TkCheck @('Smoke: the new version answers, and not with a server error', 'match', '^[1-4][0-9][0-9]$', '15', '000 = no answer. 5xx = the new version fails on a harmless request.', 'get-pod-logs diagnose-503', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['smoke'])", '', "$($Opt['max-time'])")
            Invoke-TkCheck @("Smoke: the new version answers like the current one ($($Opt['want']))", 'eq', "$($Opt['want'])", '15', 'The same request gets another HTTP status from the new version than from the current one. If that is what the new version is meant to do, go on by hand with shift-image-traffic.', 'get-pod-logs', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['smoke'])", '', "$($Opt['max-time'])")
        } else {
            Invoke-TkSkip @('Smoke request', 'the entry in the image list has no smoke address')
        }
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
