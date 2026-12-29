# =============================================================================
# check-pod-connectivity.ps1 - Test from one pod whether a TCP port of another pod (or of an IP address) accepts connections.
#
# Category  : 11-networking (Networking and Connectivity)
# Operation : read-only
# Help      : .\check-pod-connectivity.ps1 --help   (or check-pod-connectivity.bat /?)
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
  check-pod-connectivity  (version 1.0.0, category 11-networking)

PURPOSE
  Test from one pod whether a TCP port of another pod (or of an IP address)
  accepts connections.

SIMPLE EXPLANATION
  Networking is like the aisles, doors and phone lines of the store: the
  paths people and messages travel. This script inspects the network paths
  and tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-pod-connectivity.sh --port VALUE [OPTIONS]
  Windows       check-pod-connectivity.bat --port VALUE [OPTIONS]
  PowerShell    .\check-pod-connectivity.ps1 --port VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --port VALUE          Destination TCP port

OPTIONAL ARGUMENTS
  --to-pod VALUE        Destination pod
  --to-namespace VALUE  Namespace of the destination pod (default: the
                        namespace of the test pod)
  --to-ip VALUE         Destination IP address or host name (instead of
                        --to-pod)
  --from-pod VALUE      Test pod to run the check from (create it with
                        deploy-curl-test-pod) [default: profile
                        TEST_POD_NAME]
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
    ./check-pod-connectivity.sh --namespace demo --to-pod grocery-api-7d9f8b6c5-x2x4q --port 8080
    ./check-pod-connectivity.sh --namespace demo --to-ip 10.244.1.15 --port 5432
    ./check-pod-connectivity.sh --namespace other --to-pod grocery-api-7d9f8b6c5-x2x4q --to-namespace demo --port 8080
  Windows
    check-pod-connectivity.bat --namespace demo --to-pod grocery-api-7d9f8b6c5-x2x4q --port 8080
    check-pod-connectivity.bat --namespace demo --to-ip 10.244.1.15 --port 5432
    check-pod-connectivity.bat --namespace other --to-pod grocery-api-7d9f8b6c5-x2x4q --to-namespace demo --port 8080

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pod <to-pod> --namespace=<to-namespace> -o go-template=<fields>
  kubectl get pod <from-pod> -o go-template=<fields>
  kubectl exec <from-pod> -- nc -z -w 5 <to-ip> <port>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Direct pod-to-pod calls bypass the Service. With Istio STRICT mTLS a plain
  TCP connect may still succeed while requests fail; use verify-mtls for
  that.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get pods
  create pods/exec (in the namespace of the test pod)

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
  check-service-connectivity, check-tcp-port, check-network-policy,
  deploy-curl-test-pod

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
Initialize-Tk @{ Name = 'check-pod-connectivity'; Purpose = 'Test from one pod whether a TCP port of another pod (or of an IP address) accepts connections.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'to-pod' 'value' '' 'k8sname' 0 'Destination pod'
Add-TkArg 'to-namespace' 'value' '' 'label' 0 'Namespace of the destination pod (default: the namespace of the test pod)'
Add-TkArg 'to-ip' 'value' '' 'host' 0 'Destination IP address or host name (instead of --to-pod)'
Add-TkArg 'port' 'value' '' 'port' 1 'Destination TCP port'
Add-TkArg 'from-pod' 'value' '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod to run the check from (create it with deploy-curl-test-pod)'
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
    if (-not $Opt['to-namespace']) { $Opt['to-namespace'] = "$(Get-TkVal 'NS')" }
    if ((-not $Opt['to-pod']) -and (-not $Opt['to-ip'])) {
        Invoke-TkFail @('2', 'Give --to-pod NAME or --to-ip ADDRESS.')
    }
    if ($Opt['to-pod']) {
        $Opt['to-ip'] = Get-TkValue @('ktpl', '{{.status.podIP}}', 'get', 'pod', "$($Opt['to-pod'])", "--namespace=$($Opt['to-namespace'])")
        if (-not $Opt['to-ip']) {
            Invoke-TkFail @('6', "Pod '$($Opt['to-pod'])' in namespace '$($Opt['to-namespace'])' has no IP address yet (it is not running).")
        }
    }
    Invoke-TkReport @('Pod connectivity check')
    Invoke-TkField @('From', "pod $($Opt['from-pod']) in namespace $(Get-TkVal 'NS')")
    Invoke-TkField @('To', "$($Opt['to-ip']):$($Opt['port'])")
    Invoke-TkCheck @('The test pod is Ready', 'eq', 'True', '6', 'The test pod is missing or not Ready. Create it first with deploy-curl-test-pod (it removes itself after one hour).', 'deploy-curl-test-pod get-pod-status', 'tpl', $Tpl_pod_ready, 'pod', "$($Opt['from-pod'])")
    Invoke-TkCheck @("TCP connection to $($Opt['to-ip']):$($Opt['port']) opens", 'ok', '', '15', 'No connection. Typical reasons: the container does not listen on that port, a NetworkPolicy denies it, or the destination pod is not running.', 'get-pod-ports check-network-policy get-pod-status', 'px', "$($Opt['from-pod'])", 'nc', '-z', '-w', '5', "$($Opt['to-ip'])", "$($Opt['port'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
