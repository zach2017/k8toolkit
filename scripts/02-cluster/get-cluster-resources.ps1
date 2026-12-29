# =============================================================================
# get-cluster-resources.ps1 - Count the main kinds of resources in the cluster.
#
# Category  : 02-cluster (Cluster Management)
# Operation : read-only
# Help      : .\get-cluster-resources.ps1 --help   (or get-cluster-resources.bat /?)
#
# Generated from registry/02-cluster.yaml by tools/generate.py.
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
  get-cluster-resources  (version 1.0.0, category 02-cluster)

PURPOSE
  Count the main kinds of resources in the cluster.

SIMPLE EXPLANATION
  A cluster is like the whole grocery store: many departments working
  together under one roof. This script reads the current cluster parts and
  shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current cluster parts.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-cluster-resources.sh [OPTIONS]
  Windows       get-cluster-resources.bat [OPTIONS]
  PowerShell    .\get-cluster-resources.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./get-cluster-resources.sh
    ./get-cluster-resources.sh --output json
  Windows
    get-cluster-resources.bat
    get-cluster-resources.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A kind you may not list is shown as UNKNOWN, not as zero.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version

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
  get-cluster-inventory, get-cluster-api-resources, get-namespace-resources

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
  https://kubernetes.io/docs/concepts/overview/components/
  https://kubernetes.io/docs/tasks/debug/debug-cluster/
  https://kubernetes.io/docs/reference/using-api/health-checks/
============================================================
'@
Initialize-Tk @{ Name = 'get-cluster-resources'; Purpose = 'Count the main kinds of resources in the cluster.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_one_per_item = (@'
{{range .items}}x{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Cluster resource counts')
    Invoke-TkStat @('Nodes', 'nodes', 'count', 'ctpl', $Tpl_one_per_item, 'nodes')
    Invoke-TkStat @('Namespaces', 'namespaces', 'count', 'ctpl', $Tpl_one_per_item, 'namespaces')
    Invoke-TkStat @('Deployments', 'deployments', 'count', 'ctpl', $Tpl_one_per_item, 'deployments', '--all-namespaces')
    Invoke-TkStat @('StatefulSets', 'statefulSets', 'count', 'ctpl', $Tpl_one_per_item, 'statefulsets', '--all-namespaces')
    Invoke-TkStat @('DaemonSets', 'daemonSets', 'count', 'ctpl', $Tpl_one_per_item, 'daemonsets', '--all-namespaces')
    Invoke-TkStat @('Jobs', 'jobs', 'count', 'ctpl', $Tpl_one_per_item, 'jobs', '--all-namespaces')
    Invoke-TkStat @('CronJobs', 'cronJobs', 'count', 'ctpl', $Tpl_one_per_item, 'cronjobs', '--all-namespaces')
    Invoke-TkStat @('Pods', 'pods', 'count', 'ctpl', $Tpl_one_per_item, 'pods', '--all-namespaces')
    Invoke-TkStat @('Services', 'services', 'count', 'ctpl', $Tpl_one_per_item, 'services', '--all-namespaces')
    Invoke-TkStat @('Ingresses', 'ingresses', 'count', 'ctpl', $Tpl_one_per_item, 'ingresses', '--all-namespaces')
    Invoke-TkStat @('ConfigMaps', 'configMaps', 'count', 'ctpl', $Tpl_one_per_item, 'configmaps', '--all-namespaces')
    Invoke-TkStat @('Secrets (count only)', 'secrets', 'count', 'ctpl', $Tpl_one_per_item, 'secrets', '--all-namespaces')
    Invoke-TkStat @('PersistentVolumeClaims', 'persistentVolumeClaims', 'count', 'ctpl', $Tpl_one_per_item, 'persistentvolumeclaims', '--all-namespaces')
    Invoke-TkStat @('PersistentVolumes', 'persistentVolumes', 'count', 'ctpl', $Tpl_one_per_item, 'persistentvolumes')
    Invoke-TkStat @('StorageClasses', 'storageClasses', 'count', 'ctpl', $Tpl_one_per_item, 'storageclasses')
    Invoke-TkStat @('CustomResourceDefinitions', 'customResourceDefinitions', 'count', 'ctpl', $Tpl_one_per_item, 'customresourcedefinitions')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
