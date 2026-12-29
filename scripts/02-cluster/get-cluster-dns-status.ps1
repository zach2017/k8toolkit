# =============================================================================
# get-cluster-dns-status.ps1 - Check the cluster DNS deployment, its Service and its endpoints.
#
# Category  : 02-cluster (Cluster Management)
# Operation : read-only
# Help      : .\get-cluster-dns-status.ps1 --help   (or get-cluster-dns-status.bat /?)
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
  get-cluster-dns-status  (version 1.0.0, category 02-cluster)

PURPOSE
  Check the cluster DNS deployment, its Service and its endpoints.

SIMPLE EXPLANATION
  Networking is like the aisles, doors and phone lines of the store: the
  paths people and messages travel. This script reads the current network
  paths and shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current network paths.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-cluster-dns-status.sh [OPTIONS]
  Windows       get-cluster-dns-status.bat [OPTIONS]
  PowerShell    .\get-cluster-dns-status.ps1 [OPTIONS]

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
    ./get-cluster-dns-status.sh
    ./get-cluster-dns-status.sh --output json
  Windows
    get-cluster-dns-status.bat
    get-cluster-dns-status.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get service kube-dns --namespace=kube-system -o jsonpath={.spec.clusterIP}
  kubectl get endpointslices --namespace=kube-system --selector=kubernetes.io/service-name=kube-dns
  -o jsonpath={.items[*].endpoints[*].addresses[*]}

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list service
  get, list endpointslices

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
  check-core-dns, check-dns-resolution, diagnose-dns, deploy-dns-test-pod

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
Initialize-Tk @{ Name = 'get-cluster-dns-status'; Purpose = 'Check the cluster DNS deployment, its Service and its endpoints.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('Cluster DNS status')
    Invoke-TkShow @('DNS deployments (name ready/desired)', 'fn', 'tk_ready_summary', 'kube-system', 'deployments', 'k8s-app=kube-dns')
    Invoke-TkCheck @('A DNS deployment with label k8s-app=kube-dns exists', 'nonempty', '', '15', 'No CoreDNS/kube-dns deployment was found in kube-system. Some platforms name it differently; then check your provider''s documentation.', 'check-core-dns', 'fn', 'tk_ready_summary', 'kube-system', 'deployments', 'k8s-app=kube-dns')
    Invoke-TkCheck @('DNS pods are ready', 'nomatch', ' 0/', '15', 'The DNS deployment exists but has no ready pods. Service names cannot be resolved.', 'get-pod-logs diagnose-dns', 'fn', 'tk_ready_summary', 'kube-system', 'deployments', 'k8s-app=kube-dns')
    Invoke-TkShow @('DNS Service cluster IP', 'k', 'get', 'service', 'kube-dns', '--namespace=kube-system', '-o', 'jsonpath={.spec.clusterIP}')
    Invoke-TkCheck @('The DNS Service has endpoints', 'nonempty', '', '15', 'The kube-dns Service has no ready endpoints.', 'get-service-endpoints diagnose-dns', 'k', 'get', 'endpointslices', '--namespace=kube-system', '--selector=kubernetes.io/service-name=kube-dns', '-o', 'jsonpath={.items[*].endpoints[*].addresses[*]}')
    Invoke-TkShow @('Cluster DNS domain (from the profile)', 'fn', 'tk_value', 'CFG.CLUSTER_DNS_DOMAIN')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
