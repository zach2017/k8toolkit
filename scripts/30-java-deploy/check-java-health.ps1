# =============================================================================
# check-java-health.ps1 - Ask one application whether it is alive and ready (Spring Boot health endpoints on the management port).
#
# Category  : 30-java-deploy (Java Deployment)
# Operation : read-only
# Help      : .\check-java-health.ps1 --help   (or check-java-health.bat /?)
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
  check-java-health  (version 1.0.0, category 30-java-deploy)

PURPOSE
  Ask one application whether it is alive and ready (Spring Boot health
  endpoints on the management port).

SIMPLE EXPLANATION
  A shop assistant can be at work (alive) and still not ready to serve
  because the till is starting up. Kubernetes asks both questions again and
  again: a pod that is not alive is restarted, a pod that is not ready
  simply gets no customers for a while.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-java-health.sh --name VALUE [OPTIONS]
  Windows       check-java-health.bat --name VALUE [OPTIONS]
  PowerShell    .\check-java-health.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Application (also the name of its Helm release,
                        Deployment and Service)

OPTIONAL ARGUMENTS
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
    ./check-java-health.sh --namespace demo --name java-api-server
    ./check-java-health.sh --namespace demo --name java-web-client --from-pod tk-mesh-test
    ./check-java-health.sh --namespace demo --name java-api-server --output json
  Windows
    check-java-health.bat --namespace demo --name java-api-server
    check-java-health.bat --namespace demo --name java-web-client --from-pod tk-mesh-test
    check-java-health.bat --namespace demo --name java-api-server --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pod <from-pod> -o go-template=<fields>
  kubectl exec <from-pod> -- curl --silent --max-time <max-time> <base>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The request is sent from a test pod inside the cluster, so it works
  without a route at the gateway. With STRICT mutual TLS use a test pod with
  a sidecar (deploy-mesh-test-pod, --from-pod tk-mesh-test).
  Liveness and readiness are the same endpoints the kubelet uses for its
  probes.
  The management port 8081 is never routed from the gateway.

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
  check-java-readiness, check-java-metrics, get-java-application-status,
  deploy-curl-test-pod, diagnose-probe-failure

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
Initialize-Tk @{ Name = 'check-java-health'; Purpose = 'Ask one application whether it is alive and ready (Spring Boot health endpoints on the management port).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'enum:java-home,java-web-client,java-api-server,java-service-client,java-admin,java-mtls-server,java-mtls-client' 1 'Application (also the name of its Helm release, Deployment and Service)'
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
    $Opt['base'] = "http://$($Opt['name']).$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):8081/actuator/health"
    Invoke-TkReport @("Health of $($Opt['name'])")
    Invoke-TkField @('From', "pod $($Opt['from-pod']) in namespace $(Get-TkVal 'NS')")
    Invoke-TkField @('Address', "$($Opt['base'])")
    Invoke-TkCheck @('The test pod is Ready', 'eq', 'True', '6', 'The test pod is missing or not Ready. Create it with deploy-curl-test-pod (inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test).', 'deploy-curl-test-pod deploy-mesh-test-pod', 'tpl', '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}', 'pod', "$($Opt['from-pod'])")
    Invoke-TkCheck @('Liveness: the application is running (200)', 'eq', '200', '15', '000 = no answer (pod not running, wrong name, or blocked by a network or mesh policy). 503 = the application says it is broken and will be restarted.', 'get-java-application-status get-java-application-logs diagnose-service', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['base'])/liveness", '', "$($Opt['max-time'])")
    Invoke-TkCheck @('Readiness: the application accepts requests (200)', 'eq', '200', '15', '503 = the application runs but is not ready (still starting, or shutting down). Kubernetes sends it no traffic meanwhile.', 'get-java-application-logs diagnose-probe-failure', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['base'])/readiness", '', "$($Opt['max-time'])")
    Invoke-TkShow @('Overall health', 'px', "$($Opt['from-pod'])", 'curl', '--silent', '--max-time', "$($Opt['max-time'])", "$($Opt['base'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
