# =============================================================================
# check-cluster-connectivity.ps1 - Check the network path from this computer to the API server, step by step.
#
# Category  : 02-cluster (Cluster Management)
# Operation : read-only
# Help      : .\check-cluster-connectivity.ps1 --help   (or check-cluster-connectivity.bat /?)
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
  check-cluster-connectivity  (version 1.0.0, category 02-cluster)

PURPOSE
  Check the network path from this computer to the API server, step by step.

SIMPLE EXPLANATION
  Networking is like the aisles, doors and phone lines of the store: the
  paths people and messages travel. This script inspects the network paths
  and tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-cluster-connectivity.sh [OPTIONS]
  Windows       check-cluster-connectivity.bat [OPTIONS]
  PowerShell    .\check-cluster-connectivity.ps1 [OPTIONS]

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
    ./check-cluster-connectivity.sh
    ./check-cluster-connectivity.sh --output json
  Windows
    check-cluster-connectivity.bat
    check-cluster-connectivity.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get --raw=/version
  kubectl get --raw=/readyz

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  HTTPS_PROXY and NO_PROXY in your shell affect both kubectl and this check.

REQUIRED DEPENDENCIES
  kubectl, curl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get on the non-resource URL /readyz

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl, curl not found on PATH.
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
  check-cluster-access, check-api-server, check-aks-connectivity,
  check-kubeconfig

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
Initialize-Tk @{ Name = 'check-cluster-connectivity'; Purpose = 'Check the network path from this computer to the API server, step by step.'; Deps = 'kubectl curl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('Cluster connectivity check')
    Invoke-TkField @('Context', "$(Get-TkVal 'CTX')")
    Invoke-TkShow @('API server address', 'fn', 'tk_server_url')
    Invoke-TkCheck @('A context is selected', 'ok', '', '14', 'No usable context. Run check-kubeconfig.', 'check-kubeconfig list-contexts', 'fn', 'tk_context_exists')
    Invoke-TkCheck @('The address answers over HTTPS', 'ok', '', '11', 'No TCP/TLS connection to the API server address. Check VPN, firewall, proxy settings and, for private clusters, private DNS.', 'check-aks-private-cluster check-internet-connectivity', 'fn', 'tk_api_tcp_check')
    Invoke-TkCheck @('The API server accepts your credentials', 'ok', '', '10', 'The server answered but refused the request. Refresh credentials.', 'azure-login get-aks-credentials', 'k', 'get', '--raw=/version')
    Invoke-TkCheck @('The API server is ready', 'ok', '', '4', 'The server is reachable but not ready.', 'check-api-server', 'k', 'get', '--raw=/readyz')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
