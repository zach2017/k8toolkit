# =============================================================================
# get-running-images.ps1 - List every container image that pods run right now, per workload - in all namespaces, or in one.
#
# Category  : 49-image-upgrades (Image List and Upgrades)
# Operation : read-only
# Help      : .\get-running-images.ps1 --help   (or get-running-images.bat /?)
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
  get-running-images  (version 1.0.0, category 49-image-upgrades)

PURPOSE
  List every container image that pods run right now, per workload - in all
  namespaces, or in one.

SIMPLE EXPLANATION
  This script walks along every shelf of the store and writes down what
  really stands there - every product, in every aisle. The stock book
  (list-images) says what should be there; this is what is there.

WHEN TO USE
  - You want the full picture of what runs in the cluster, also parts that
    other people installed.
  - A security notice names an image and you need to know where it runs.
  - After an upgrade, to see that no pod still runs the old image.

USAGE
  Linux/macOS   ./get-running-images.sh [OPTIONS]
  Windows       get-running-images.bat [OPTIONS]
  PowerShell    .\get-running-images.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Only this namespace (default: all namespaces)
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
    ./get-running-images.sh
    ./get-running-images.sh --namespace demo
    ./get-running-images.sh --output csv --output-file ./output/running-images.csv
  Windows
    get-running-images.bat
    get-running-images.bat --namespace demo
    get-running-images.bat --output csv --output-file .\output/running-images.csv

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl get pods --all-namespaces -o go-template=<workload, containers, images>   (with
  --namespace: only that namespace)

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  One line per workload, container and image; PODS counts the pods that run
  it. During an upgrade one workload can show two lines for a moment.
  Init containers and sidecars are listed too (for example istio-proxy).
  The image is shown as the pod spec names it. To see the exact digest a
  node pulled, use get-pod-images.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  Read pods in all namespaces (or in the one given with --namespace).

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
  list-images, compare-images, get-pod-images, get-image-pull-errors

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
Initialize-Tk @{ Name = 'get-running-images'; Purpose = 'List every container image that pods run right now, per workload - in all namespaces, or in one.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Only this namespace (default: all namespaces)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html' 0 'Output format: table, text, json, yaml, csv, markdown, html (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkTable @('NAMESPACE,WORKLOAD,CONTAINER,IMAGE,PODS', 'fn', 'tk_images_running', "$($Opt['namespace'])")
}

Start-Tk { Invoke-Main }
