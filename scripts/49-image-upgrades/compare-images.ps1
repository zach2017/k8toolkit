# =============================================================================
# compare-images.ps1 - Compare the image list with the cluster - does every service run the version the list says?
#
# Category  : 49-image-upgrades (Image List and Upgrades)
# Operation : read-only
# Help      : .\compare-images.ps1 --help   (or compare-images.bat /?)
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
  compare-images  (version 1.0.0, category 49-image-upgrades)

PURPOSE
  Compare the image list with the cluster - does every service run the
  version the list says?

SIMPLE EXPLANATION
  Stock-taking: the stock book says what should stand on the shelf, the
  shelf shows what stands there. This script lays both side by side and
  marks every line that differs.

WHEN TO USE
  - Before an upgrade, to see where you start from.
  - After an upgrade or a rollback, to see that list and cluster agree.
  - As a regular check (for example in a pipeline): exit code 20 means
    something differs.

USAGE
  Linux/macOS   ./compare-images.sh [OPTIONS]
  Windows       compare-images.bat [OPTIONS]
  PowerShell    .\compare-images.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Only this namespace (default: all namespaces)
  --image-list VALUE    Image list to use (default: IMAGE_LIST_FILE of the
                        profile, else config/images.yaml)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, text, json, yaml, csv,
                        markdown, html (default: profile value, else table)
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
    ./compare-images.sh
    ./compare-images.sh --namespace demo
    ./compare-images.sh --output markdown
  Windows
    compare-images.bat
    compare-images.bat --namespace demo
    compare-images.bat --output markdown

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  The image list (config/images.yaml or --image-list) is read; no tool is started for that.
  kubectl get deployments --all-namespaces -o go-template=<name, containers, images>   (with
  --namespace: only that namespace)
  kubectl get pods --all-namespaces -o go-template=<workload, containers, images>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  SAME: the service runs the listed version. DIFFERENT: it runs another one.
  NOT DEPLOYED: the list has the service, the cluster has no Deployment of
  that name. UPGRADE IN PROGRESS: a new-version lane exists
  (get-image-upgrade-status).
  Services are compared with their Deployment. Pinned platform images are
  compared with every pod that runs the same image name; NOT RUNNING there
  only means that the component is not installed.
  Images are compared by name and version; the registry in front is ignored,
  so a copy in your own registry counts as the same image.
  Components installed by a chart of another project (Istio, KEDA and
  others) are not compared: their chart version is the pin.
  get-running-images shows their images.
  Exit code 0: nothing differs. Exit code 20: at least one line says
  DIFFERENT.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  Read deployments and pods in all namespaces (or in the one given with
  --namespace).

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  list-images, get-running-images, upgrade-image, set-image-version,
  get-image-upgrade-status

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
Initialize-Tk @{ Name = 'compare-images'; Purpose = 'Compare the image list with the cluster - does every service run the version the list says?'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Only this namespace (default: all namespaces)'
Add-TkArg 'image-list' 'value' '' 'file' 0 'Image list to use (default: IMAGE_LIST_FILE of the profile, else config/images.yaml)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html' 0 'Output format: table, text, json, yaml, csv, markdown, html (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkTable @('SERVICE,NAMESPACE,LISTED,RUNNING,STATE', 'fn', 'tk_images_compare', "$($Opt['namespace'])")
    $Opt['different'] = Get-TkValueTry @('count', 'grep', 'DIFFERENT', 'fn', 'tk_images_compare', "$($Opt['namespace'])")
    if (($Opt['different']) -and ("$($Opt['different'])" -cne '0')) {
        Invoke-TkFail @('20', "$($Opt['different']) line(s) differ from the image list. Roll out the listed version with upgrade-image --name SERVICE, or record what runs with set-image-version.")
    }
}

Start-Tk { Invoke-Main }
