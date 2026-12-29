# =============================================================================
# check-core-dns.ps1 - Check that CoreDNS is running and that its Service has endpoints.
#
# Category  : 02-cluster (Cluster Management)
# Operation : read-only
# Help      : .\check-core-dns.ps1 --help   (or check-core-dns.bat /?)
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
  check-core-dns  (version 1.0.0, category 02-cluster)

PURPOSE
  Check that CoreDNS is running and that its Service has endpoints.

SIMPLE EXPLANATION
  Networking is like the aisles, doors and phone lines of the store: the
  paths people and messages travel. This script inspects the network paths
  and tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-core-dns.sh [OPTIONS]
  Windows       check-core-dns.bat [OPTIONS]
  PowerShell    .\check-core-dns.ps1 [OPTIONS]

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
    ./check-core-dns.sh
    ./check-core-dns.sh --output json
  Windows
    check-core-dns.bat
    check-core-dns.bat --output json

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
  kubectl get events --namespace=kube-system --field-selector=type=Warning -o go-template=<fields>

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
  get, list events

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
  get-cluster-dns-status, check-dns-resolution, diagnose-dns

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
Initialize-Tk @{ Name = 'check-core-dns'; Purpose = 'Check that CoreDNS is running and that its Service has endpoints.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_warn_events = (@'
{{range .items}}{{.metadata.namespace}} {{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.120s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('CoreDNS check')
    Invoke-TkCheck @('A DNS deployment exists in kube-system', 'nonempty', '', '15', 'No deployment with label k8s-app=kube-dns. Cluster DNS is missing or named differently on this platform.', 'get-cluster-addons', 'fn', 'tk_ready_summary', 'kube-system', 'deployments', 'k8s-app=kube-dns')
    Invoke-TkCheck @('DNS pods are ready', 'nomatch', ' 0/', '15', 'No DNS pod is ready, so service names cannot be resolved.', 'get-pod-logs get-pod-events', 'fn', 'tk_ready_summary', 'kube-system', 'deployments', 'k8s-app=kube-dns')
    Invoke-TkCheck @('The kube-dns Service exists', 'nonempty', '', '15', 'The kube-dns Service is missing.', 'get-services', 'k', 'get', 'service', 'kube-dns', '--namespace=kube-system', '-o', 'jsonpath={.spec.clusterIP}')
    Invoke-TkCheck @('The kube-dns Service has endpoints', 'nonempty', '', '15', 'No ready endpoints behind kube-dns.', 'get-service-endpoints', 'k', 'get', 'endpointslices', '--namespace=kube-system', '--selector=kubernetes.io/service-name=kube-dns', '-o', 'jsonpath={.items[*].endpoints[*].addresses[*]}')
    Invoke-TkEvidence @('Recent warning events in kube-system', 'ctpl', $Tpl_warn_events, 'events', '--namespace=kube-system', '--field-selector=type=Warning')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
