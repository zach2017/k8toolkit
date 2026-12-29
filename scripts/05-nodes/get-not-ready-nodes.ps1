# =============================================================================
# get-not-ready-nodes.ps1 - List nodes that are not Ready or are cordoned.
#
# Category  : 05-nodes (Node Management)
# Operation : read-only
# Help      : .\get-not-ready-nodes.ps1 --help   (or get-not-ready-nodes.bat /?)
#
# Generated from registry/05-nodes.yaml by tools/generate.py.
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
  get-not-ready-nodes  (version 1.0.0, category 05-nodes)

PURPOSE
  List nodes that are not Ready or are cordoned.

SIMPLE EXPLANATION
  A node is like one work area of the store with its own counters and power
  outlets; employees (pods) are placed on it. This script reads the current
  nodes and shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current nodes.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-not-ready-nodes.sh [OPTIONS]
  Windows       get-not-ready-nodes.bat [OPTIONS]
  PowerShell    .\get-not-ready-nodes.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --selector VALUE      Label selector, for example app=grocery-api
  --watch               Refresh until stopped with Ctrl+C or --timeout
  --interval VALUE      Seconds between refreshes [default: 5]
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, text, json, yaml, csv,
                        markdown, html, native (default: profile value, else
                        table)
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
    ./get-not-ready-nodes.sh
    ./get-not-ready-nodes.sh --output json
  Windows
    get-not-ready-nodes.bat
    get-not-ready-nodes.bat --output json

EXPECTED OUTPUT
  One row per node that needs attention. 'No resources found' means every
  node is Ready and schedulable.

WHAT IT RUNS
  kubectl get nodes [--selector=<selector>] -o go-template=<columns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: sometimes required (depends on your cluster
  RBAC).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list nodes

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
  diagnose-node, get-node-conditions, uncordon-node, get-terminating-pods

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
  https://kubernetes.io/docs/concepts/architecture/nodes/
  https://kubernetes.io/docs/tasks/administer-cluster/safely-drain-node/
  https://kubernetes.io/docs/concepts/scheduling-eviction/taint-and-toleration/
============================================================
'@
Initialize-Tk @{ Name = 'get-not-ready-nodes'; Purpose = 'List nodes that are not Ready or are cordoned.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'selector' 'value' '' 'selector' 0 'Label selector, for example app=grocery-api'
Add-TkArg 'watch' 'flag' '' '' 0 'Refresh until stopped with Ctrl+C or --timeout'
Add-TkArg 'interval' 'value' '5' 'posint' 0 'Seconds between refreshes'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html,native' 0 'Output format: table, text, json, yaml, csv, markdown, html, native (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_rows = (@'
{{range .items}}{{$bad := false}}{{if .spec.unschedulable}}{{$bad = true}}{{end}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$bad = true}}{{end}}{{end}}{{if $bad}}{{.metadata.name}}{{"\t"}}{{range .status.conditions}}{{if eq .type "Ready"}}{{if eq .status "True"}}Ready{{else}}NotReady{{end}}{{end}}{{end}}{{if .spec.unschedulable}},SchedulingDisabled{{end}}{{"\t"}}{{range $k, $v := .metadata.labels}}{{if gt (len $k) 24}}{{if eq (slice $k 0 24) "node-role.kubernetes.io/"}}{{slice $k 24}},{{end}}{{end}}{{end}}{{"\t"}}{{.status.nodeInfo.kubeletVersion}}{{"\t"}}{{range .status.addresses}}{{if eq .type "InternalIP"}}{{.address}}{{end}}{{end}}{{"\t"}}{{.status.capacity.cpu}}{{"\t"}}{{.status.capacity.memory}}{{"\t"}}{{.metadata.creationTimestamp}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    $a = @('NAME,STATUS,ROLES,VERSION,INTERNAL-IP,CPU,MEMORY,AGE:age', $Tpl_rows, 'nodes')
    if ($Opt['selector']) { $a += "--selector=$($Opt['selector'])" }
    Invoke-TkClist $a
}

Start-Tk { Invoke-Main }
