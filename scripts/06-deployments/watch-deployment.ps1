# =============================================================================
# watch-deployment.ps1 - Refresh the status of Deployments every few seconds until Ctrl+C or the time limit.
#
# Category  : 06-deployments (Deployments and Workloads)
# Operation : read-only
# Help      : .\watch-deployment.ps1 --help   (or watch-deployment.bat /?)
#
# Generated from registry/06-deployments.yaml by tools/generate.py.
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
  watch-deployment  (version 1.0.0, category 06-deployments)

PURPOSE
  Refresh the status of Deployments every few seconds until Ctrl+C or the
  time limit.

SIMPLE EXPLANATION
  A Deployment is like the staffing plan for one counter: it says how many
  employees should be working and which uniform (image) they wear. This
  script refreshes the view of the deployments every few seconds until you
  stop it or the time limit ends.

WHEN TO USE
  - You are waiting for a change to finish.
  - You want to see behaviour over time.

USAGE
  Linux/macOS   ./watch-deployment.sh [OPTIONS]
  Windows       watch-deployment.bat [OPTIONS]
  PowerShell    .\watch-deployment.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Only this Deployment
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --all-namespaces      Search every namespace
  --selector VALUE      Label selector, for example app=grocery-api
  --watch               Refresh until stopped with Ctrl+C or --timeout
  --interval VALUE      Seconds between refreshes [default: 5]
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, text (default: profile value,
                        else table)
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
    ./watch-deployment.sh --namespace demo --name grocery-api --interval 2 --timeout 5m
  Windows
    watch-deployment.bat --namespace demo --name grocery-api --interval 2 --timeout 5m

EXPECTED OUTPUT
  A table with one row per item. Columns: NAMESPACE, NAME, READY,
  UP-TO-DATE, AVAILABLE, AGE, IMAGES.
  With --output json, yaml, csv, markdown or html the same rows are printed
  in that format.

WHAT IT RUNS
  kubectl get deployments [--selector=<selector>] [--field-selector=metadata.name=<name>] -o
  go-template=<columns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Stops after --timeout so it can never run forever.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list deployments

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
  wait-for-deployment, watch-pods, watch-replica-count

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
  https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
  https://kubernetes.io/docs/concepts/workloads/controllers/job/
  https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/
============================================================
'@
Initialize-Tk @{ Name = 'watch-deployment'; Purpose = 'Refresh the status of Deployments every few seconds until Ctrl+C or the time limit.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 0 'Only this Deployment'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'all-namespaces' 'flag' '' '' 0 'Search every namespace'
Add-TkArg 'selector' 'value' '' 'selector' 0 'Label selector, for example app=grocery-api'
Add-TkArg 'watch' 'flag' '' '' 0 'Refresh until stopped with Ctrl+C or --timeout'
Add-TkArg 'interval' 'value' '5' 'posint' 0 'Seconds between refreshes'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text' 0 'Output format: table, text (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_rows = (@'
{{range .items}}{{.metadata.namespace}}{{"\t"}}{{.metadata.name}}{{"\t"}}{{or .status.readyReplicas 0}}/{{or .spec.replicas 0}}{{"\t"}}{{or .status.updatedReplicas 0}}{{"\t"}}{{or .status.availableReplicas 0}}{{"\t"}}{{.metadata.creationTimestamp}}{{"\t"}}{{range $i, $e := .spec.template.spec.containers}}{{if $i}},{{end}}{{$e.image}}{{end}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['watch'] = 'true'
    $a = @('NAMESPACE,NAME,READY,UP-TO-DATE,AVAILABLE,AGE:age,IMAGES', $Tpl_rows, 'deployments')
    if ($Opt['selector']) { $a += "--selector=$($Opt['selector'])" }
    if ($Opt['name']) { $a += "--field-selector=metadata.name=$($Opt['name'])" }
    Invoke-TkList $a
}

Start-Tk { Invoke-Main }
