# =============================================================================
# get-kind-cluster-status.ps1 - Check that a Kind cluster exists, its node containers run and its API server answers.
#
# Category  : 18-kind (Kind (local clusters))
# Operation : local (no cluster change)
# Help      : .\get-kind-cluster-status.ps1 --help   (or get-kind-cluster-status.bat /?)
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
  get-kind-cluster-status  (version 1.0.0, category 18-kind)

PURPOSE
  Check that a Kind cluster exists, its node containers run and its API
  server answers.

SIMPLE EXPLANATION
  Kind is like a practice store built inside a warehouse: small, cheap and
  safe to experiment in. This script reads the current Kind clusters and
  shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current Kind clusters.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-kind-cluster-status.sh [OPTIONS]
  Windows       get-kind-cluster-status.bat [OPTIONS]
  PowerShell    .\get-kind-cluster-status.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --cluster-name VALUE  Kind cluster name (as shown by list-kind-clusters)
                        [default: profile CLUSTER_NAME]
  --fail-on-warning     Return exit code 20 when warnings are found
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
    ./get-kind-cluster-status.sh --cluster-name demo-cluster
    ./get-kind-cluster-status.sh --cluster-name demo-cluster --output json
  Windows
    get-kind-cluster-status.bat --cluster-name demo-cluster
    get-kind-cluster-status.bat --cluster-name demo-cluster --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  docker info --format {{.ServerVersion}}
  kind get clusters
  docker ps --all --filter=label=io.x-k8s.kind.cluster=<cluster-name> --format {{.Names}}:
  {{.Status}} ({{.Image}})
  docker ps --all --filter=label=io.x-k8s.kind.cluster=<cluster-name> --filter=status=exited
  --format {{.Names}}
  kubectl --context=kind-<cluster-name> --request-timeout=10s get --raw=/readyz

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  docker, kind, kubectl

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): docker, kind, kubectl not found on PATH.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.

RELATED SCRIPTS
  list-kind-clusters, get-kind-nodes, get-cluster-status,
  check-cluster-connectivity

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
Initialize-Tk @{ Name = 'get-kind-cluster-status'; Purpose = 'Check that a Kind cluster exists, its node containers run and its API server answers.'; Deps = 'docker kind kubectl' } $TkHelp
Add-TkArg 'cluster-name' 'value' '@CFG:CLUSTER_NAME' 'name' 0 'Kind cluster name (as shown by list-kind-clusters)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkRequire @('cluster-name')
    Invoke-TkLreport @('Kind cluster status')
    Invoke-TkField @('Cluster', "$($Opt['cluster-name'])")
    Invoke-TkField @('kubectl context', "kind-$($Opt['cluster-name'])")
    Invoke-TkCheck @('kind is installed', 'ok', '', '3', 'The kind command was not found on PATH.', 'install-local-tool check-kind', 'fn', 'tk_tool_version', 'kind')
    Invoke-TkCheck @('Docker is running', 'ok', '', '4', 'Kind needs a running Docker engine.', 'get-docker-status', 'x', 'docker', 'info', '--format', '{{.ServerVersion}}')
    Invoke-TkCheck @('The cluster exists', 'nonempty', '', '6', 'kind does not know a cluster with this name.', 'list-kind-clusters', 'grep', "^$($Opt['cluster-name'])`$", 'x', 'kind', 'get', 'clusters')
    Invoke-TkEvidence @('Node containers', 'x', 'docker', 'ps', '--all', "--filter=label=io.x-k8s.kind.cluster=$($Opt['cluster-name'])", '--format', '{{.Names}}: {{.Status}} ({{.Image}})')
    Invoke-TkWcheck @('No node container is stopped', 'empty', '', '4', 'A stopped node container means the cluster is down. Start it with ''docker start NAME'' (Docker restarts Kind nodes after a reboot only when they were running).', 'get-kind-nodes get-docker-containers', 'x', 'docker', 'ps', '--all', "--filter=label=io.x-k8s.kind.cluster=$($Opt['cluster-name'])", '--filter=status=exited', '--format', '{{.Names}}')
    Invoke-TkCheck @("The kubectl context kind-$($Opt['cluster-name']) exists", 'ok', '', '14', 'kubectl has no context for this cluster. Create one with get-kind-kubeconfig.', 'list-contexts get-kind-kubeconfig', 'fn', 'tk_context_exists', "kind-$($Opt['cluster-name'])")
    Invoke-TkCheck @('The API server answers', 'ok', '', '4', "The API server did not answer on the kind-$($Opt['cluster-name']) context.", 'check-cluster-connectivity check-api-server', 'x', 'kubectl', "--context=kind-$($Opt['cluster-name'])", '--request-timeout=10s', 'get', '--raw=/readyz')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
