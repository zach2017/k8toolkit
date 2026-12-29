# =============================================================================
# get-cluster-network-info.ps1 - Show what can be read about the cluster network (DNS, pod ranges, network plugin).
#
# Category  : 02-cluster (Cluster Management)
# Operation : read-only
# Help      : .\get-cluster-network-info.ps1 --help   (or get-cluster-network-info.bat /?)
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
  get-cluster-network-info  (version 1.0.0, category 02-cluster)

PURPOSE
  Show what can be read about the cluster network (DNS, pod ranges, network
  plugin).

SIMPLE EXPLANATION
  Networking is like the aisles, doors and phone lines of the store: the
  paths people and messages travel. This script reads the current network
  paths and shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current network paths.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-cluster-network-info.sh [OPTIONS]
  Windows       get-cluster-network-info.bat [OPTIONS]
  PowerShell    .\get-cluster-network-info.ps1 [OPTIONS]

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
    ./get-cluster-network-info.sh
    ./get-cluster-network-info.sh --output json
  Windows
    get-cluster-network-info.bat
    get-cluster-network-info.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get service kube-dns --namespace=kube-system -o jsonpath={.spec.clusterIP}
  kubectl get service kubernetes --namespace=default -o jsonpath={.spec.clusterIP}
  kubectl get nodes -o go-template=<fields>
  kubectl get ingressclasses -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The Service address range is a setting of the API server and is not
  exposed as a resource; the Service IPs above show a sample from it.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list service
  get, list nodes
  get, list ingressclasses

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
  get-network-summary, get-network-policies, get-aks-network-profile,
  get-cluster-dns-status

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
Initialize-Tk @{ Name = 'get-cluster-network-info'; Purpose = 'Show what can be read about the cluster network (DNS, pod ranges, network plugin).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('Cluster network information')
    Invoke-TkShow @('DNS Service cluster IP', 'k', 'get', 'service', 'kube-dns', '--namespace=kube-system', '-o', 'jsonpath={.spec.clusterIP}')
    Invoke-TkShow @('API Service cluster IP', 'k', 'get', 'service', 'kubernetes', '--namespace=default', '-o', 'jsonpath={.spec.clusterIP}')
    Invoke-TkShow @('Cluster DNS domain (from the profile)', 'fn', 'tk_value', 'CFG.CLUSTER_DNS_DOMAIN')
    Invoke-TkEvidence @('Pod address range per node', 'ctpl', '{{range .items}}{{.metadata.name}}: {{or .spec.podCIDR "(not set on the Node object)"}}{{"\n"}}{{end}}', 'nodes')
    Invoke-TkEvidence @('DaemonSets in kube-system (network plugin and proxy usually appear here)', 'fn', 'tk_ready_summary', 'kube-system', 'daemonsets', '')
    Invoke-TkEvidence @('IngressClasses', 'ctpl', '{{range .items}}{{.metadata.name}} ({{.spec.controller}}){{"\n"}}{{end}}', 'ingressclasses')
    Invoke-TkShow @('Gateway API', 'fn', 'tk_component_state', 'gateway-api')
    Invoke-TkShow @('Istio', 'fn', 'tk_component_state', 'istio')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
