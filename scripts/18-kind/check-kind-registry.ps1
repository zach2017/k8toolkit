# =============================================================================
# check-kind-registry.ps1 - Check that the local registry runs, is reachable from this computer and is wired into the Kind nodes.
#
# Category  : 18-kind (Kind (local clusters))
# Operation : local (no cluster change)
# Help      : .\check-kind-registry.ps1 --help   (or check-kind-registry.bat /?)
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
  check-kind-registry  (version 1.0.0, category 18-kind)

PURPOSE
  Check that the local registry runs, is reachable from this computer and is
  wired into the Kind nodes.

SIMPLE EXPLANATION
  Kind is like a practice store built inside a warehouse: small, cheap and
  safe to experiment in. This script inspects the Kind clusters and tells
  you PASS or FAIL for each thing it looked at. It only looks; it never
  fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-kind-registry.sh [OPTIONS]
  Windows       check-kind-registry.bat [OPTIONS]
  PowerShell    .\check-kind-registry.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --cluster-name VALUE  Kind cluster name (as shown by list-kind-clusters)
                        [default: profile CLUSTER_NAME]
  --registry-name VALUE Name of the registry container [default:
                        kind-registry]
  --registry-port VALUE Port of the registry on this computer [default:
                        5001]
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
    ./check-kind-registry.sh --cluster-name demo-cluster
    ./check-kind-registry.sh --cluster-name demo-cluster --output json
  Windows
    check-kind-registry.bat --cluster-name demo-cluster
    check-kind-registry.bat --cluster-name demo-cluster --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  docker inspect --type=container <registry-name> --format {{.State.Running}}
  docker port <registry-name>
  curl -sS -o <devnull> -m 5 -w %{http_code} http://localhost:<registry-port>/v2/
  docker network inspect kind --format {{range .Containers}}{{println .Name}}{{end}}
  kind get nodes --name=<cluster-name>
  docker exec <node> test -f /etc/containerd/certs.d/localhost:<registry-port>/hosts.toml
  docker exec <node> grep -q config_path /etc/containerd/config.toml
  curl -sS -m 5 http://localhost:<registry-port>/v2/_catalog

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  docker, curl, kind

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): docker, curl, kind not found on PATH.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.

RELATED SCRIPTS
  create-local-registry, connect-kind-registry, check-kind-network,
  diagnose-image-pull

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
Initialize-Tk @{ Name = 'check-kind-registry'; Purpose = 'Check that the local registry runs, is reachable from this computer and is wired into the Kind nodes.'; Deps = 'docker curl kind' } $TkHelp
Add-TkArg 'cluster-name' 'value' '@CFG:CLUSTER_NAME' 'name' 0 'Kind cluster name (as shown by list-kind-clusters)'
Add-TkArg 'registry-name' 'value' 'kind-registry' 'name' 0 'Name of the registry container'
Add-TkArg 'registry-port' 'value' '5001' 'port' 0 'Port of the registry on this computer'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkRequire @('cluster-name')
    Invoke-TkLreport @('Kind local registry check')
    Invoke-TkField @('Registry on this computer', "localhost:$($Opt['registry-port'])")
    Invoke-TkField @('Registry as seen by the nodes', "$($Opt['registry-name']):5000")
    Invoke-TkCheck @('The registry container exists and runs', 'eq', 'true', '6', 'No running container with this name. Run create-local-registry.', 'create-local-registry get-docker-containers', 'x', 'docker', 'inspect', '--type=container', "$($Opt['registry-name'])", '--format', '{{.State.Running}}')
    Invoke-TkShow @('Published port', 'x', 'docker', 'port', "$($Opt['registry-name'])")
    Invoke-TkCheck @('The registry answers on this computer', 'ok', '', '11', "Nothing answered on http://localhost:$($Opt['registry-port'])/v2/.", 'get-docker-containers create-local-registry', 'x', 'curl', '-sS', '-o', "$(Get-TkVal 'DEVNULL')", '-m', '5', '-w', '%{http_code}', "http://localhost:$($Opt['registry-port'])/v2/")
    Invoke-TkCheck @('The registry is attached to the ''kind'' Docker network', 'nonempty', '', '4', 'The nodes cannot reach the registry by name. Run connect-kind-registry.', 'connect-kind-registry check-kind-network', 'grep', "$($Opt['registry-name'])", 'x', 'docker', 'network', 'inspect', 'kind', '--format', '{{range .Containers}}{{println .Name}}{{end}}')
    $Opt['node'] = Get-TkValueTry @('first', '1', 'x', 'kind', 'get', 'nodes', "--name=$($Opt['cluster-name'])")
    if ($Opt['node']) {
        Invoke-TkCheck @("Node $($Opt['node']) knows the registry (hosts.toml)", 'ok', '', '14', "The node has no registry configuration for localhost:$($Opt['registry-port']). Run connect-kind-registry.", 'connect-kind-registry', 'x', 'docker', 'exec', "$($Opt['node'])", 'test', '-f', "/etc/containerd/certs.d/localhost:$($Opt['registry-port'])/hosts.toml")
        Invoke-TkWcheck @("Node $($Opt['node']) reads /etc/containerd/certs.d", 'ok', '', '14', 'containerd on this node ignores the registry configuration (no config_path). Use load-image-into-kind, or recreate the cluster with registry support.', 'load-image-into-kind', 'x', 'docker', 'exec', "$($Opt['node'])", 'grep', '-q', 'config_path', '/etc/containerd/config.toml')
    } else {
        Invoke-TkSkip @('Node configuration', "no nodes found for cluster $($Opt['cluster-name'])")
    }
    Invoke-TkEvidence @('Repositories in the registry', 'x', 'curl', '-sS', '-m', '5', "http://localhost:$($Opt['registry-port'])/v2/_catalog")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
