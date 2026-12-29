# =============================================================================
# get-kind-nodes.ps1 - List the node containers of a Kind cluster with image, status and published ports.
#
# Category  : 18-kind (Kind (local clusters))
# Operation : local (no cluster change)
# Help      : .\get-kind-nodes.ps1 --help   (or get-kind-nodes.bat /?)
#
# Generated from registry/18-kind.yaml by tools/generate.py.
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
  get-kind-nodes  (version 1.0.0, category 18-kind)

PURPOSE
  List the node containers of a Kind cluster with image, status and
  published ports.

SIMPLE EXPLANATION
  Kind is like a practice store built inside a warehouse: small, cheap and
  safe to experiment in. This script reads the current Kind clusters and
  shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current Kind clusters.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-kind-nodes.sh [OPTIONS]
  Windows       get-kind-nodes.bat [OPTIONS]
  PowerShell    .\get-kind-nodes.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --cluster-name VALUE  Kind cluster name (as shown by list-kind-clusters)
                        [default: profile CLUSTER_NAME]
  --output VALUE        Output format: table, json, csv, yaml, markdown,
                        html, text (default: profile value, else table)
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
    ./get-kind-nodes.sh --cluster-name demo-cluster
    ./get-kind-nodes.sh --cluster-name demo-cluster --output json
  Windows
    get-kind-nodes.bat --cluster-name demo-cluster
    get-kind-nodes.bat --cluster-name demo-cluster --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  docker ps --all --filter=label=io.x-k8s.kind.cluster=<cluster-name> --format
  {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Each Kind node is a Docker container. IMAGE shows the Kubernetes version
  of the node (kindest/node:vX.Y.Z).
  An empty table means no cluster with that name exists on this computer.

REQUIRED DEPENDENCIES
  docker

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): docker not found on PATH.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.

RELATED SCRIPTS
  list-kind-clusters, get-nodes, check-kind-port-mappings,
  get-docker-containers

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
  docs/07-Kind-Guide.md
  https://kind.sigs.k8s.io/docs/user/quick-start/
  https://kind.sigs.k8s.io/docs/user/local-registry/
  https://kind.sigs.k8s.io/docs/user/loadbalancer/
============================================================
'@
Initialize-Tk @{ Name = 'get-kind-nodes'; Purpose = 'List the node containers of a Kind cluster with image, status and published ports.'; Deps = 'docker' } $TkHelp
Add-TkArg 'cluster-name' 'value' '@CFG:CLUSTER_NAME' 'name' 0 'Kind cluster name (as shown by list-kind-clusters)'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,json,csv,yaml,markdown,html,text' 0 'Output format: table, json, csv, yaml, markdown, html, text (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkRequire @('cluster-name')
    Invoke-TkTable @('NODE,IMAGE,STATUS,PORTS', 'x', 'docker', 'ps', '--all', "--filter=label=io.x-k8s.kind.cluster=$($Opt['cluster-name'])", '--format', '{{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}')
}

Start-Tk { Invoke-Main }
