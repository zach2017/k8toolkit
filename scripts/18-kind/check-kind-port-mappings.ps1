# =============================================================================
# check-kind-port-mappings.ps1 - Show which ports of a Kind cluster are published on this computer and what to do when none are.
#
# Category  : 18-kind (Kind (local clusters))
# Operation : local (no cluster change)
# Help      : .\check-kind-port-mappings.ps1 --help   (or check-kind-port-mappings.bat /?)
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
  check-kind-port-mappings  (version 1.0.0, category 18-kind)

PURPOSE
  Show which ports of a Kind cluster are published on this computer and what
  to do when none are.

SIMPLE EXPLANATION
  A Kind cluster lives inside Docker, like a shop inside a shopping mall. A
  port mapping is a door from the street straight into the shop. Doors can
  only be built when the shop is built. If your cluster has none, you use
  the mall's side entrance instead: a port-forward.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-kind-port-mappings.sh [OPTIONS]
  Windows       check-kind-port-mappings.bat [OPTIONS]
  PowerShell    .\check-kind-port-mappings.ps1 [OPTIONS]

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
    ./check-kind-port-mappings.sh --cluster-name demo-cluster
    ./check-kind-port-mappings.sh --cluster-name demo-cluster --output json
  Windows
    check-kind-port-mappings.bat --cluster-name demo-cluster
    check-kind-port-mappings.bat --cluster-name demo-cluster --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  docker ps --filter=label=io.x-k8s.kind.cluster=<cluster-name> --format {{.Names}}: {{.Ports}}
  docker ps --filter=label=io.x-k8s.kind.cluster=<cluster-name> --format {{.Ports}}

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
  port-forward-ingress-gateway, get-kind-nodes, check-loadbalancer-status,
  port-forward-service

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
Initialize-Tk @{ Name = 'check-kind-port-mappings'; Purpose = 'Show which ports of a Kind cluster are published on this computer and what to do when none are.'; Deps = 'docker' } $TkHelp
Add-TkArg 'cluster-name' 'value' '@CFG:CLUSTER_NAME' 'name' 0 'Kind cluster name (as shown by list-kind-clusters)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkRequire @('cluster-name')
    Invoke-TkLreport @('Kind port mappings')
    Invoke-TkField @('Cluster', "$($Opt['cluster-name'])")
    Invoke-TkEvidence @('Published ports per node', 'x', 'docker', 'ps', "--filter=label=io.x-k8s.kind.cluster=$($Opt['cluster-name'])", '--format', '{{.Names}}: {{.Ports}}')
    Invoke-TkWcheck @('Port 80 of a node is published (HTTP)', 'nonempty', '', '4', 'No host port is mapped to port 80 of a node. This is normal for a cluster created without extraPortMappings.', 'port-forward-ingress-gateway port-forward-service', 'grep', ':80->|->80/', 'x', 'docker', 'ps', "--filter=label=io.x-k8s.kind.cluster=$($Opt['cluster-name'])", '--format', '{{.Ports}}')
    Invoke-TkWcheck @('Port 443 of a node is published (HTTPS)', 'nonempty', '', '4', 'No host port is mapped to port 443 of a node. This is normal for a cluster created without extraPortMappings.', 'port-forward-ingress-gateway port-forward-service', 'grep', ':443->|->443/', 'x', 'docker', 'ps', "--filter=label=io.x-k8s.kind.cluster=$($Opt['cluster-name'])", '--format', '{{.Ports}}')
    Invoke-TkSection @('If no ports are published')
    Invoke-TkInfoline @('Port mappings are fixed when a Kind cluster is created; they cannot be added later, and this toolkit never recreates your cluster.')
    Invoke-TkInfoline @('Alternative 1 (works everywhere): port-forward-ingress-gateway --local-port 8443 opens https://localhost:8443 to the Istio gateway.')
    Invoke-TkInfoline @('Alternative 2: run cloud-provider-kind, which gives LoadBalancer Services a reachable address on Linux (and through a local proxy on macOS and Windows).')
    Invoke-TkInfoline @('With a port-forward, add the demo host names to your hosts file pointing at 127.0.0.1 (see configure-demo-hosts).')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
