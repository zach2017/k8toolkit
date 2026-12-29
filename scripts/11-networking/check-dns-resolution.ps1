# =============================================================================
# check-dns-resolution.ps1 - Test from inside the cluster that DNS names resolve (all four forms of a Service name, or any host name).
#
# Category  : 11-networking (Networking and Connectivity)
# Operation : read-only
# Help      : .\check-dns-resolution.ps1 --help   (or check-dns-resolution.bat /?)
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
  check-dns-resolution  (version 1.0.0, category 11-networking)

PURPOSE
  Test from inside the cluster that DNS names resolve (all four forms of a
  Service name, or any host name).

SIMPLE EXPLANATION
  DNS is the cluster's phone book. A Service can be looked up under four
  spellings, from a short nickname to the full official name: service,
  service.namespace, service.namespace.svc and
  service.namespace.svc.cluster.local. This script tries each spelling from
  inside the cluster and shows which ones the phone book knows.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-dns-resolution.sh [OPTIONS]
  Windows       check-dns-resolution.bat [OPTIONS]
  PowerShell    .\check-dns-resolution.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --service VALUE       Test the four DNS forms of this Service
  --service-namespace VALUE
                        Namespace of the Service (default: the namespace of
                        the test pod)
  --host VALUE          Test this host name instead (default: the API server
                        Service)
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
    ./check-dns-resolution.sh --namespace demo --service grocery-api
    ./check-dns-resolution.sh --namespace demo --service keycloak --service-namespace keycloak
    ./check-dns-resolution.sh --namespace demo --host keycloak.demo.local
  Windows
    check-dns-resolution.bat --namespace demo --service grocery-api
    check-dns-resolution.bat --namespace demo --service keycloak --service-namespace keycloak
    check-dns-resolution.bat --namespace demo --host keycloak.demo.local

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pod <from-pod> -o go-template=<fields>
  kubectl exec <from-pod> -- sh -c getent hosts $0 || nslookup $0 <service>
  kubectl exec <from-pod> -- sh -c getent hosts $0 || nslookup $0 <service>.<service-namespace>
  kubectl exec <from-pod> -- sh -c getent hosts $0 || nslookup $0 <service>.<service-namespace>.svc
  kubectl exec <from-pod> -- sh -c getent hosts $0 || nslookup $0
  <service>.<service-namespace>.svc.<domain>
  kubectl exec <from-pod> -- sh -c getent hosts $0 || nslookup $0 <host>
  kubectl exec <from-pod> -- cat /etc/resolv.conf

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The search line in /etc/resolv.conf shows the real cluster DNS domain. Not
  every cluster uses cluster.local; set CLUSTER_DNS_DOMAIN in your profile
  to match.
  External host names (for example keycloak.demo.local) resolve inside the
  cluster only when cluster DNS knows them.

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

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  get-service-dns, check-core-dns, get-cluster-dns-status, diagnose-dns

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
Initialize-Tk @{ Name = 'check-dns-resolution'; Purpose = 'Test from inside the cluster that DNS names resolve (all four forms of a Service name, or any host name).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'service' 'value' '' 'k8sname' 0 'Test the four DNS forms of this Service'
Add-TkArg 'service-namespace' 'value' '' 'label' 0 'Namespace of the Service (default: the namespace of the test pod)'
Add-TkArg 'host' 'value' '' 'host' 0 'Test this host name instead (default: the API server Service)'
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
    if (-not $Opt['service-namespace']) { $Opt['service-namespace'] = "$(Get-TkVal 'NS')" }
    Invoke-TkReport @('DNS resolution check')
    Invoke-TkField @('From', "pod $($Opt['from-pod']) in namespace $(Get-TkVal 'NS')")
    Invoke-TkField @('Cluster DNS domain (from the profile)', "$(Get-TkVal 'DOMAIN')")
    Invoke-TkCheck @('The test pod is Ready', 'eq', 'True', '6', 'The test pod is missing or not Ready. Create it first with deploy-curl-test-pod (it removes itself after one hour).', 'deploy-curl-test-pod get-pod-status', 'tpl', $Tpl_pod_ready, 'pod', "$($Opt['from-pod'])")
    if ($Opt['service']) {
        if ("$($Opt['service-namespace'])" -ceq "$(Get-TkVal 'NS')") {
            Invoke-TkCheck @("$($Opt['service'])  (short name, same namespace only)", 'ok', '', '15', 'The short name did not resolve.', 'get-services check-core-dns', 'px', "$($Opt['from-pod'])", 'sh', '-c', 'getent hosts $0 || nslookup $0', "$($Opt['service'])")
        } else {
            Invoke-TkSkip @("$($Opt['service'])  (short name)", 'short names only work inside the Service''s own namespace')
        }
        Invoke-TkCheck @("$($Opt['service']).$($Opt['service-namespace'])", 'ok', '', '15', 'The name did not resolve.', 'get-services check-core-dns', 'px', "$($Opt['from-pod'])", 'sh', '-c', 'getent hosts $0 || nslookup $0', "$($Opt['service']).$($Opt['service-namespace'])")
        Invoke-TkCheck @("$($Opt['service']).$($Opt['service-namespace']).svc", 'ok', '', '15', 'The name did not resolve.', 'get-services check-core-dns', 'px', "$($Opt['from-pod'])", 'sh', '-c', 'getent hosts $0 || nslookup $0', "$($Opt['service']).$($Opt['service-namespace']).svc")
        Invoke-TkCheck @("$($Opt['service']).$($Opt['service-namespace']).svc.$(Get-TkVal 'DOMAIN')", 'ok', '', '15', 'The fully qualified name did not resolve. If the other forms work, CLUSTER_DNS_DOMAIN in your profile is probably not the domain this cluster uses.', 'get-cluster-dns-status display-config', 'px', "$($Opt['from-pod'])", 'sh', '-c', 'getent hosts $0 || nslookup $0', "$($Opt['service']).$($Opt['service-namespace']).svc.$(Get-TkVal 'DOMAIN')")
    } else {
        if (-not $Opt['host']) { $Opt['host'] = "kubernetes.default.svc.$(Get-TkVal 'DOMAIN')" }
        Invoke-TkCheck @("$($Opt['host'])", 'ok', '', '15', 'The name did not resolve from inside the cluster.', 'check-core-dns get-cluster-dns-status', 'px', "$($Opt['from-pod'])", 'sh', '-c', 'getent hosts $0 || nslookup $0', "$($Opt['host'])")
    }
    Invoke-TkEvidence @('Resolver settings of the test pod (/etc/resolv.conf)', 'px', "$($Opt['from-pod'])", 'cat', '/etc/resolv.conf')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
