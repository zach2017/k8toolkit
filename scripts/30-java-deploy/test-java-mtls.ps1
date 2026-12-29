# =============================================================================
# test-java-mtls.ps1 - Run the mutual TLS demonstrations of java-mtls-client against java-mtls-server - one call that must work and three that must be refused.
#
# Category  : 30-java-deploy (Java Deployment)
# Operation : read-only
# Help      : .\test-java-mtls.ps1 --help   (or test-java-mtls.bat /?)
#
# Generated from registry/30-java-deploy.yaml by tools/generate.py.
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
  test-java-mtls  (version 1.0.0, category 30-java-deploy)

PURPOSE
  Run the mutual TLS demonstrations of java-mtls-client against
  java-mtls-server - one call that must work and three that must be refused.

SIMPLE EXPLANATION
  Four visitors try the bank vault. The first shows a valid ID card and
  checks the bank's licence: he gets in. The second shows no card. The third
  does not believe the licence. The fourth asked for another bank. The last
  three must stay outside - if any of them gets in, the vault is not safe.

WHEN TO USE
  - After configuration changes.
  - To prove both the allowed and the rejected case.

USAGE
  Linux/macOS   ./test-java-mtls.sh [OPTIONS]
  Windows       test-java-mtls.bat [OPTIONS]
  PowerShell    .\test-java-mtls.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --client VALUE        Service of the client application [default:
                        java-mtls-client]
  --port VALUE          Port of the client application [default: 8080]
  --from-pod VALUE      Test pod to call from (deploy-curl-test-pod; inside
                        a mesh: deploy-mesh-test-pod and --from-pod
                        tk-mesh-test) [default: profile TEST_POD_NAME]
  --max-time VALUE      Seconds to wait for an answer [default: 10]
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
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
    ./test-java-mtls.sh --namespace demo
    ./test-java-mtls.sh --namespace demo --from-pod tk-mesh-test
    ./test-java-mtls.sh --namespace demo --output json
  Windows
    test-java-mtls.bat --namespace demo
    test-java-mtls.bat --namespace demo --from-pod tk-mesh-test
    test-java-mtls.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pod <from-pod> -o go-template=<fields>
  kubectl exec <from-pod> -- curl --silent --max-time 60 <base>/call/all

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The request is sent from a test pod inside the cluster, so it works
  without a route at the gateway. With STRICT mutual TLS use a test pod with
  a sidecar (deploy-mesh-test-pod, --from-pod tk-mesh-test).
  For the three controlled failures 200 means 'refused, as it must be'. The
  client application turns the outcome into a status so that this script can
  check it.
  An HTTP 200 from an ordinary request does not prove mutual TLS. These
  checks prove it by showing that the same call fails as soon as the
  certificate, the trust or the name is taken away.
  This is mutual TLS done by the applications themselves. Mutual TLS done by
  the mesh is tested with verify-mtls and test-mtls-rejection.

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

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  configure-java-mtls, deploy-java-mtls-server, deploy-java-mtls-client,
  verify-mtls, test-invalid-certificate, validate-certificate-chain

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
  docs/23-Java25-Spring-Boot.md
  https://helm.sh/docs/helm/helm_upgrade/
  https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
  https://docs.spring.io/spring-boot/reference/actuator/endpoints.html
============================================================
'@
Initialize-Tk @{ Name = 'test-java-mtls'; Purpose = 'Run the mutual TLS demonstrations of java-mtls-client against java-mtls-server - one call that must work and three that must be refused.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'client' 'value' 'java-mtls-client' 'k8sname' 0 'Service of the client application'
Add-TkArg 'port' 'value' '8080' 'port' 0 'Port of the client application'
Add-TkArg 'from-pod' 'value' '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod to call from (deploy-curl-test-pod; inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test)'
Add-TkArg 'max-time' 'value' '10' 'posint' 0 'Seconds to wait for an answer'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['base'] = "http://$($Opt['client']).$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):$($Opt['port'])"
    Invoke-TkReport @('Java mutual TLS test')
    Invoke-TkField @('From', "pod $($Opt['from-pod']) in namespace $(Get-TkVal 'NS')")
    Invoke-TkField @('Client application', "$($Opt['base'])")
    Invoke-TkCheck @('The test pod is Ready', 'eq', 'True', '6', 'The test pod is missing or not Ready. Create it with deploy-curl-test-pod (inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test).', 'deploy-curl-test-pod deploy-mesh-test-pod', 'tpl', '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}', 'pod', "$($Opt['from-pod'])")
    Invoke-TkCheck @('The client application answers', 'eq', '200', '15', 'java-mtls-client did not answer. Deploy it (deploy-java-mtls-client) and check its status.', 'get-java-application-status deploy-java-mtls-client', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['base'])/", '', "$($Opt['max-time'])")
    Invoke-TkCheck @('With a client certificate the call works', 'eq', '200', '15', '502 = the handshake or the server refused the call. Typical reasons: the certificates in the two Secrets do not come from the same CA, the server name in the address is not in the server certificate, a certificate expired, or the client name is not on the server''s guest list. Inside a mesh the port 8443 of the server needs a mutual TLS exception.', 'configure-java-mtls validate-certificate-chain verify-certificate-san get-java-application-logs enable-workload-mtls', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['base'])/call", '', '30')
    Invoke-TkCheck @('Without a client certificate the server refuses', 'eq', '200', '15', '502 = the call was NOT refused (the server does not insist on a certificate), or the server could not be reached at all, which proves nothing. The report below says which.', 'get-java-application-logs', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['base'])/call/no-client-certificate", '', '30')
    Invoke-TkCheck @('A client that does not trust the CA refuses the server', 'eq', '200', '15', '502 = the client accepted a server certificate it should not trust, or the server could not be reached.', 'get-java-application-logs', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['base'])/call/untrusted-server", '', '30')
    Invoke-TkCheck @('A wrong host name is refused (host name verification)', 'eq', '200', '15', '502 = the client accepted a certificate that was not issued for the address it called, or the server could not be reached.', 'verify-certificate-san get-java-application-logs', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['base'])/call/wrong-host-name", '', '30')
    Invoke-TkEvidence @('Report of the client application (no secrets: certificates are public, keys are never shown)', 'px', "$($Opt['from-pod'])", 'curl', '--silent', '--max-time', '60', "$($Opt['base'])/call/all")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
