# =============================================================================
# check-kind-network.ps1 - Inspect the Docker network of Kind and explain which address means what.
#
# Category  : 18-kind (Kind (local clusters))
# Operation : local (no cluster change)
# Help      : .\check-kind-network.ps1 --help   (or check-kind-network.bat /?)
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
  check-kind-network  (version 1.0.0, category 18-kind)

PURPOSE
  Inspect the Docker network of Kind and explain which address means what.

SIMPLE EXPLANATION
  Kind is like a practice store built inside a warehouse: small, cheap and
  safe to experiment in. This script inspects the Kind clusters and tells
  you PASS or FAIL for each thing it looked at. It only looks; it never
  fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-kind-network.sh [OPTIONS]
  Windows       check-kind-network.bat [OPTIONS]
  PowerShell    .\check-kind-network.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --cluster-name VALUE  Kind cluster name (as shown by list-kind-clusters)
                        [default: profile CLUSTER_NAME]
  --registry-name VALUE Name of the registry container [default:
                        kind-registry]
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
    ./check-kind-network.sh --cluster-name demo-cluster
    ./check-kind-network.sh --cluster-name demo-cluster --output json
  Windows
    check-kind-network.bat --cluster-name demo-cluster
    check-kind-network.bat --cluster-name demo-cluster --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  docker network inspect kind --format {{.Name}}
  docker network inspect kind --format {{range .IPAM.Config}}{{println .Subnet}}{{end}}
  docker network inspect kind --format {{range .Containers}}{{println .Name .IPv4Address}}{{end}}
  docker network inspect kind --format {{range .Containers}}{{println .Name}}{{end}}

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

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
  check-kind-registry, get-docker-networks, check-kind-port-mappings,
  check-dns-resolution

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
Initialize-Tk @{ Name = 'check-kind-network'; Purpose = 'Inspect the Docker network of Kind and explain which address means what.'; Deps = 'docker' } $TkHelp
Add-TkArg 'cluster-name' 'value' '@CFG:CLUSTER_NAME' 'name' 0 'Kind cluster name (as shown by list-kind-clusters)'
Add-TkArg 'registry-name' 'value' 'kind-registry' 'name' 0 'Name of the registry container'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkRequire @('cluster-name')
    Invoke-TkLreport @('Kind network check')
    Invoke-TkCheck @('The Docker network ''kind'' exists', 'ok', '', '6', 'Kind creates this network with its first cluster. It is missing, so no Kind cluster has been created on this Docker engine.', 'list-kind-clusters get-docker-networks', 'x', 'docker', 'network', 'inspect', 'kind', '--format', '{{.Name}}')
    Invoke-TkShow @('Subnets', 'x', 'docker', 'network', 'inspect', 'kind', '--format', '{{range .IPAM.Config}}{{println .Subnet}}{{end}}')
    Invoke-TkEvidence @('Containers on the network (name, address)', 'x', 'docker', 'network', 'inspect', 'kind', '--format', '{{range .Containers}}{{println .Name .IPv4Address}}{{end}}')
    Invoke-TkCheck @("The nodes of cluster $($Opt['cluster-name']) are on the network", 'nonempty', '', '6', 'No node container of this cluster is attached.', 'get-kind-nodes', 'grep', "^$($Opt['cluster-name'])-", 'x', 'docker', 'network', 'inspect', 'kind', '--format', '{{range .Containers}}{{println .Name}}{{end}}')
    Invoke-TkWcheck @('The registry container is on the network', 'nonempty', '', '4', 'The registry is not attached, so nodes cannot pull from it. Run connect-kind-registry (only needed if you use the local registry).', 'connect-kind-registry', 'grep', "$($Opt['registry-name'])", 'x', 'docker', 'network', 'inspect', 'kind', '--format', '{{range .Containers}}{{println .Name}}{{end}}')
    Invoke-TkSection @('Which ''localhost'' is which')
    Invoke-TkInfoline @('Your computer: localhost:5001 is the registry; localhost:PORT reaches the cluster only through a published port or a port-forward.')
    Invoke-TkInfoline @("A Kind node: 'localhost' is the node itself. It reaches the registry as $($Opt['registry-name']):5000 over this Docker network.")
    Invoke-TkInfoline @('A pod: ''localhost'' is the pod itself. It reaches other pods through Service names such as grocery-api.demo.svc.cluster.local.')
    Invoke-TkInfoline @("Image names stay localhost:5001/NAME:TAG everywhere; each node translates that name to $($Opt['registry-name']):5000.")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
