# =============================================================================
# check-tcp-port.ps1 - Check whether a TCP port accepts connections, from this computer or from a test pod.
#
# Category  : 11-networking (Networking and Connectivity)
# Operation : read-only
# Help      : .\check-tcp-port.ps1 --help   (or check-tcp-port.bat /?)
#
# Generated from registry/11-networking.yaml by tools/generate.py.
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
  check-tcp-port  (version 1.0.0, category 11-networking)

PURPOSE
  Check whether a TCP port accepts connections, from this computer or from a
  test pod.

SIMPLE EXPLANATION
  Networking is like the aisles, doors and phone lines of the store: the
  paths people and messages travel. This script inspects the network paths
  and tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-tcp-port.sh --host VALUE --port VALUE [OPTIONS]
  Windows       check-tcp-port.bat --host VALUE --port VALUE [OPTIONS]
  PowerShell    .\check-tcp-port.ps1 --host VALUE --port VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --host VALUE          Host name or IP address
  --port VALUE          Service port

OPTIONAL ARGUMENTS
  --from-pod VALUE      Run the test inside this test pod instead of on this
                        computer
  --max-time VALUE      Seconds to wait for the connection [default: 5]
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./check-tcp-port.sh --host keycloak.demo.local --port 443
    ./check-tcp-port.sh --namespace demo --from-pod tk-curl-test --host postgresql.database.svc.cluster.local --port 5432
  Windows
    check-tcp-port.bat --host keycloak.demo.local --port 443
    check-tcp-port.bat --namespace demo --from-pod tk-curl-test --host postgresql.database.svc.cluster.local --port 5432

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pod <from-pod> -o go-template=<fields>
  kubectl exec <from-pod> -- nc -z -w <max-time> <host> <port>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  An open port only proves that something accepts connections. It does not
  prove the right application is behind it.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pod

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  check-service-connectivity, check-pod-connectivity, check-http-endpoint,
  check-postgresql-connectivity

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
  docs/33-Troubleshooting.md
  https://kubernetes.io/docs/concepts/services-networking/
  https://kubernetes.io/docs/concepts/services-networking/network-policies/
  https://gateway-api.sigs.k8s.io/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-service/
============================================================
'@
Initialize-Tk @{ Name = 'check-tcp-port'; Purpose = 'Check whether a TCP port accepts connections, from this computer or from a test pod.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'host' 'value' '' 'host' 1 'Host name or IP address'
Add-TkArg 'port' 'value' '' 'port' 1 'Service port'
Add-TkArg 'from-pod' 'value' '' 'k8sname' 0 'Run the test inside this test pod instead of on this computer'
Add-TkArg 'max-time' 'value' '5' 'posint' 0 'Seconds to wait for the connection'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_pod_ready = (@'
{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('TCP port check')
    Invoke-TkField @('Target', "$($Opt['host']):$($Opt['port'])")
    if ($Opt['from-pod']) {
        Invoke-TkField @('Tested from', "pod $($Opt['from-pod']) in namespace $(Get-TkVal 'NS')")
        Invoke-TkCheck @('The test pod is Ready', 'eq', 'True', '6', 'The test pod is missing or not Ready. Create it first with deploy-curl-test-pod (it removes itself after one hour).', 'deploy-curl-test-pod get-pod-status', 'tpl', $Tpl_pod_ready, 'pod', "$($Opt['from-pod'])")
        Invoke-TkCheck @("TCP port $($Opt['port']) on $($Opt['host']) accepts connections", 'ok', '', '15', 'No connection within the time limit: nothing listens there, or a firewall or NetworkPolicy drops the traffic.', 'check-network-policy get-service-endpoints check-dns-resolution', 'px', "$($Opt['from-pod'])", 'nc', '-z', '-w', "$($Opt['max-time'])", "$($Opt['host'])", "$($Opt['port'])")
    } else {
        Invoke-TkField @('Tested from', 'this computer')
        Invoke-TkCheck @("TCP port $($Opt['port']) on $($Opt['host']) accepts connections", 'ok', '', '15', 'No connection within the time limit: nothing listens there, the name does not resolve, or a firewall drops the traffic.', 'check-internet-connectivity check-cluster-connectivity', 'fn', 'tk_tcp_check', "$($Opt['host'])", "$($Opt['port'])", "$($Opt['max-time'])")
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
