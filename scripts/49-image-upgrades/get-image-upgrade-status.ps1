# =============================================================================
# get-image-upgrade-status.ps1 - Show where an upgrade stands - the version of each lane, ready pods, the share of requests on every route and the health of the new version.
#
# Category  : 49-image-upgrades (Image List and Upgrades)
# Operation : read-only
# Help      : .\get-image-upgrade-status.ps1 --help   (or get-image-upgrade-status.bat /?)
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
  get-image-upgrade-status  (version 1.0.0, category 49-image-upgrades)

PURPOSE
  Show where an upgrade stands - the version of each lane, ready pods, the
  share of requests on every route and the health of the new version.

SIMPLE EXPLANATION
  A look at both checkout lanes: which software runs on each, are they
  staffed, and how many customers are sent where.

WHEN TO USE
  - During an upgrade, to see how far it is.
  - After a script stopped with an error, before you decide to go on or to
    go back.
  - To see the routes to a service and which of them the toolkit can change.

USAGE
  Linux/macOS   ./get-image-upgrade-status.sh --name VALUE [OPTIONS]
  Windows       get-image-upgrade-status.bat --name VALUE [OPTIONS]
  PowerShell    .\get-image-upgrade-status.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Service to work on: the name of its entry in the
                        image list (also the name of its Helm release,
                        Deployment and Service)

OPTIONAL ARGUMENTS
  --max-error-rate VALUE
                        Highest share of failed requests (HTTP 5xx, in
                        percent, measured by Prometheus) that still counts
                        as healthy; off skips this check [default: 5]
  --namespace VALUE     Namespace of the service (default: the namespace of
                        its entry in the image list)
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
    ./get-image-upgrade-status.sh --name java-api-server
    ./get-image-upgrade-status.sh --name java-api-server --output json
    ./get-image-upgrade-status.sh --name java-web-client --namespace demo
  Windows
    get-image-upgrade-status.bat --name java-api-server
    get-image-upgrade-status.bat --name java-api-server --output json
    get-image-upgrade-status.bat --name java-web-client --namespace demo

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployment <name> -o go-template=<fields>
  kubectl get deployment <name>-candidate -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  'mixed' as share means that the routes do not agree (for example after a
  route change failed part of the way). set-image-traffic or
  rollback-image-upgrade makes them agree again.
  When the cluster has no Istio the routes are shown as unavailable;
  everything else still works.
  NOT CHECKED in the health lines means that Prometheus could not be asked
  or has no numbers yet. It is not a pass.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  Read deployments and pods; read VirtualServices in all namespaces; read
  Helm releases (Secrets) in the namespace; read access to Prometheus for
  the share of failed requests.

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

RELATED SCRIPTS
  upgrade-image, shift-image-traffic, promote-image-upgrade,
  rollback-image-upgrade, compare-images, get-virtual-services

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
Initialize-Tk @{ Name = 'get-image-upgrade-status'; Purpose = 'Show where an upgrade stands - the version of each lane, ready pods, the share of requests on every route and the health of the new version.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Service to work on: the name of its entry in the image list (also the name of its Helm release, Deployment and Service)'
Add-TkArg 'max-error-rate' 'value' '5' 'str' 0 'Highest share of failed requests (HTTP 5xx, in percent, measured by Prometheus) that still counts as healthy; off skips this check'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace of the service (default: the namespace of its entry in the image list)'
Add-TkArg 'image-list' 'value' '' 'file' 0 'Image list to use (default: IMAGE_LIST_FILE of the profile, else config/images.yaml)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_ready_of = (@'
{{or .status.readyReplicas 0}}/{{or .spec.replicas 0}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkImagesUse @("$($Opt['name'])")
    $Opt['listed'] = Get-TkValue @('fn', 'tk_images_get', "$($Opt['name'])", 'current')
    $Opt['before'] = Get-TkValueTry @('fn', 'tk_images_get', "$($Opt['name'])", 'previous')
    if (-not $Opt['before']) { $Opt['before'] = 'none' }
    $Opt['cur'] = Get-TkValueTry @('fn', 'tk_lane_tag', "$($Opt['name'])", 'current')
    if (-not $Opt['cur']) { $Opt['cur'] = 'not deployed' }
    $Opt['new'] = Get-TkValueTry @('fn', 'tk_lane_tag', "$($Opt['name'])", 'candidate')
    if (-not $Opt['new']) { $Opt['new'] = 'no Deployment' }
    Invoke-TkReport @("Image upgrade of $($Opt['name'])")
    Invoke-TkField @('Service', "$($Opt['name']) in namespace $(Get-TkVal 'NS')")
    Invoke-TkField @('Image list', "current $($Opt['listed']), previous $($Opt['before'])")
    Invoke-TkField @('Current version', "$($Opt['cur'])")
    Invoke-TkShow @('Current version: ready pods / wanted pods', 'tpl', $Tpl_ready_of, 'deployment', "$($Opt['name'])")
    if ((Test-TkOk @('fn', 'tk_lane_exists', "$($Opt['name'])"))) {
        Invoke-TkField @('Upgrade', 'IN PROGRESS')
        Invoke-TkField @('New version', "$($Opt['new'])")
        Invoke-TkShow @('New version: ready pods / wanted pods', 'tpl', $Tpl_ready_of, 'deployment', "$($Opt['name'])-candidate")
        Invoke-TkShow @('Share of requests for the new version (percent)', 'fn', 'tk_lane_weight', "$($Opt['name'])")
        Invoke-TkEvidence @('Routes (VirtualService, route, applies to, main lane %, new lane %, changed by)', 'fn', 'tk_lane_routes', "$($Opt['name'])")
        Invoke-TkEvidence @('Health of the new version (state, check, detail)', 'fn', 'tk_lane_gate', "$($Opt['name'])")
        Invoke-TkField @('Go on', 'test-image-candidate, shift-image-traffic, promote-image-upgrade - or go back with rollback-image-upgrade')
    } else {
        Invoke-TkField @('Upgrade', 'none in progress')
        Invoke-TkEvidence @('Routes (VirtualService, route, applies to, main lane %, new lane %, changed by)', 'fn', 'tk_lane_routes', "$($Opt['name'])")
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
