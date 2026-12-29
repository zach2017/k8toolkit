# =============================================================================
# connect-kind-registry.ps1 - Teach the nodes of a Kind cluster that localhost:5001 means the local registry container.
#
# Category  : 18-kind (Kind (local clusters))
# Operation : CHANGE (modifies resources)
# Help      : .\connect-kind-registry.ps1 --help   (or connect-kind-registry.bat /?)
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
  connect-kind-registry  (version 1.0.0, category 18-kind)

PURPOSE
  Teach the nodes of a Kind cluster that localhost:5001 means the local
  registry container.

SIMPLE EXPLANATION
  Inside a Kind node, 'localhost' means the node itself - not your computer.
  So when a node is asked to pull localhost:5001/app, it would look in the
  wrong place. This script leaves a note on every node: 'localhost:5001
  really lives at kind-registry:5000', and plugs the registry into the same
  Docker network as the nodes.

WHEN TO USE
  - A local registry must be reachable from the cluster nodes.

USAGE
  Linux/macOS   ./connect-kind-registry.sh [OPTIONS]
  Windows       connect-kind-registry.bat [OPTIONS]
  PowerShell    .\connect-kind-registry.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --cluster-name VALUE  Kind cluster name (as shown by list-kind-clusters)
                        [default: profile CLUSTER_NAME]
  --registry-name VALUE Name of the registry container [default:
                        kind-registry]
  --registry-port VALUE Port of the registry on this computer [default:
                        5001]
  --dry-run             Preview the change without applying it
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text (default: profile value, else
                        text)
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
    ./connect-kind-registry.sh --cluster-name demo-cluster
    ./connect-kind-registry.sh --cluster-name demo-cluster --dry-run
  Windows
    connect-kind-registry.bat --cluster-name demo-cluster
    connect-kind-registry.bat --cluster-name demo-cluster --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  docker inspect --type=container <registry-name> --format {{.Name}}
  kind get nodes --name=<cluster-name>
  docker exec <_> grep -q config_path /etc/containerd/config.toml
  docker exec <_> mkdir -p /etc/containerd/certs.d/localhost:<registry-port>
  docker cp <tmp>/hosts.toml <_>:/etc/containerd/certs.d/localhost:<registry-port>/hosts.toml
  docker network inspect kind --format {{range .Containers}}{{println .Name}}{{end}}
  docker network connect kind <registry-name>
  kubectl apply -f <generated manifest: ConfigMap>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Follows the official Kind local-registry guide: a hosts.toml per node, the
  registry attached to the 'kind' network, and the local-registry-hosting
  ConfigMap.
  It only works when the cluster's containerd reads /etc/containerd/certs.d.
  The script checks this on every node and tells you when it does not.
  The setting lives inside the node containers; run the script again after
  recreating the cluster.

REQUIRED DEPENDENCIES
  docker, kind, kubectl

REQUIRED PERMISSIONS
  create configmaps in kube-public (documents the registry for tools)

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): docker, kind, kubectl not found on PATH.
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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  create-local-registry, check-kind-registry, load-image-into-kind,
  check-kind-network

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
Initialize-Tk @{ Name = 'connect-kind-registry'; Purpose = 'Teach the nodes of a Kind cluster that localhost:5001 means the local registry container.'; Deps = 'docker kind kubectl' } $TkHelp
Add-TkArg 'cluster-name' 'value' '@CFG:CLUSTER_NAME' 'name' 0 'Kind cluster name (as shown by list-kind-clusters)'
Add-TkArg 'registry-name' 'value' 'kind-registry' 'name' 0 'Name of the registry container'
Add-TkArg 'registry-port' 'value' '5001' 'port' 0 'Port of the registry on this computer'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_hosts_toml = (@'
[host."http://%{registry-name}:5000"]
'@) -replace "`r", ''

$Tpl_registry_configmap = (@'
apiVersion: v1
kind: ConfigMap
metadata:
  name: local-registry-hosting
  namespace: kube-public
data:
  localRegistryHosting.v1: |
    host: "localhost:%{registry-port}"
    help: "https://kind.sigs.k8s.io/docs/user/local-registry/"
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkRequire @('cluster-name')
    if (-not (Test-TkOk @('x', 'docker', 'inspect', '--type=container', "$($Opt['registry-name'])", '--format', '{{.Name}}'))) {
        Invoke-TkFail @('6', "Registry container '$($Opt['registry-name'])' does not exist. Run create-local-registry first.")
    }
    $Opt['nodes'] = Get-TkValue @('x', 'kind', 'get', 'nodes', "--name=$($Opt['cluster-name'])")
    if (-not $Opt['nodes']) {
        Invoke-TkFail @('6', "Kind cluster '$($Opt['cluster-name'])' has no nodes (does it exist? see list-kind-clusters).")
    }
    Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/hosts.toml", $Tpl_hosts_toml)
    foreach ($i in (Get-TkItems $Opt['nodes'])) {
        $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
        if (-not (Test-TkOk @('x', 'docker', 'exec', "$($i)", 'grep', '-q', 'config_path', '/etc/containerd/config.toml'))) {
            Invoke-TkWarn @("Node $($i): containerd is not configured to read /etc/containerd/certs.d (config_path is missing). This cluster was created without registry support; use load-image-into-kind instead, or recreate the cluster as described in docs/07-Kind-Guide.md.")
        }
        Invoke-TkExec @('docker', 'exec', "$($i)", 'mkdir', '-p', "/etc/containerd/certs.d/localhost:$($Opt['registry-port'])")
        Invoke-TkExec @('docker', 'cp', "$(Get-TkVal 'TMP')/hosts.toml", "$($i):/etc/containerd/certs.d/localhost:$($Opt['registry-port'])/hosts.toml")
    }
    $Opt['attached'] = Get-TkValueTry @('grep', "$($Opt['registry-name'])", 'x', 'docker', 'network', 'inspect', 'kind', '--format', '{{range .Containers}}{{println .Name}}{{end}}')
    if (-not $Opt['attached']) {
        Invoke-TkExec @('docker', 'network', 'connect', 'kind', "$($Opt['registry-name'])")
    } else {
        Invoke-TkNote @("Registry '$($Opt['registry-name'])' is already attached to the 'kind' network.")
    }
    $Opt['context'] = "kind-$($Opt['cluster-name'])"
    Invoke-TkCapply @($Tpl_registry_configmap)
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Done. Push with: docker push localhost:$($Opt['registry-port'])/NAME:TAG   and use the same name in your Deployment.")
    }
}

Start-Tk { Invoke-Main }
