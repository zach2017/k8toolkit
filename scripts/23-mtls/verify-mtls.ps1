# =============================================================================
# verify-mtls.ps1 - Verify mutual TLS in a namespace with evidence from configuration, controlled tests and (when available) telemetry.
#
# Category  : 23-mtls (Mutual TLS (Istio-managed and Java-managed))
# Operation : read-only
# Help      : .\verify-mtls.ps1 --help   (or verify-mtls.bat /?)
#
# Generated from registry/23-mtls.yaml by tools/generate.py.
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
  verify-mtls  (version 1.0.0, category 23-mtls)

PURPOSE
  Verify mutual TLS in a namespace with evidence from configuration,
  controlled tests and (when available) telemetry.

SIMPLE EXPLANATION
  One piece of evidence is a hint; several that agree are proof. This script
  asks the rule book (configuration), sends one visitor with a badge and one
  without (controlled tests) and reads the doormen's own notes (telemetry).

WHEN TO USE
  - Right after an installation or change.
  - Before you tell someone it works.

USAGE
  Linux/macOS   ./verify-mtls.sh [OPTIONS]
  Windows       verify-mtls.bat [OPTIONS]
  PowerShell    .\verify-mtls.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --service VALUE       Service to use for the controlled connection tests
                        (default: tests are skipped)
  --port VALUE          Port of that Service [default: 8080]
  --path VALUE          Path to request in the tests [default: /]
  --max-time VALUE      Seconds to wait for an answer [default: 10]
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
    ./verify-mtls.sh --namespace demo
    ./verify-mtls.sh --namespace demo --service java-api-server --path /api/hello
    ./verify-mtls.sh --namespace demo --service java-api-server --output json
  Windows
    verify-mtls.bat --namespace demo
    verify-mtls.bat --namespace demo --service java-api-server --path /api/hello
    verify-mtls.bat --namespace demo --service java-api-server --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pods -o go-template=<fields>
  kubectl get destinationrules.networking.istio.io -o go-template=<fields>
  kubectl get peerauthentications.security.istio.io -o go-template=<fields>
  kubectl get pod tk-mesh-test -o name
  kubectl get pod tk-nonmesh-test -o name

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  An HTTP 200 alone proves nothing: in PERMISSIVE mode it comes back for
  plain text too. The refused plain-text caller in part 2 is the decisive
  test.
  Part 2 needs the test pods (deploy-mesh-test-pod, deploy-nonmesh-test-pod)
  and --service. Part 3 needs Prometheus with the Istio metrics; on Bash it
  also needs jq.
  Certificates are a fourth kind of evidence: get-proxy-certificates and
  get-spiffe-identity show what a sidecar really holds.

REQUIRED DEPENDENCIES
  kubectl
  Optional: jq.

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pods
  get, list destinationrules
  get, list peerauthentications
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
  get-mtls-status, test-mtls-success, test-mtls-rejection,
  get-proxy-certificates, generate-mtls-report, diagnose-mtls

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
  docs/18-mTLS-Explained.md
  https://istio.io/latest/docs/concepts/security/#mutual-tls-authentication
  https://istio.io/latest/docs/reference/config/security/peer_authentication/
  https://istio.io/latest/docs/tasks/security/authentication/mtls-migration/
  https://docs.spring.io/spring-boot/reference/features/ssl.html
============================================================
'@
Initialize-Tk @{ Name = 'verify-mtls'; Purpose = 'Verify mutual TLS in a namespace with evidence from configuration, controlled tests and (when available) telemetry.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'service' 'value' '' 'k8sname' 0 'Service to use for the controlled connection tests (default: tests are skipped)'
Add-TkArg 'port' 'value' '8080' 'port' 0 'Port of that Service'
Add-TkArg 'path' 'value' '/' 'path-abs' 0 'Path to request in the tests'
Add-TkArg 'max-time' 'value' '10' 'posint' 0 'Seconds to wait for an answer'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_no_sidecar_pods = (@'
{{range $p := .items}}{{if eq .status.phase "Running"}}{{$has := false}}{{range .spec.containers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{range .spec.initContainers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{if not $has}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Mutual TLS verification')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkSection @('1. Configuration')
    Invoke-TkCheck @('The namespace enforces mutual TLS (STRICT)', 'match', '^STRICT', '15', 'The mode in force is not STRICT, so plain-text connections are accepted.', 'enable-mtls-strict get-mtls-status', 'fn', 'tk_mtls_effective', "$(Get-TkVal 'NS')")
    Invoke-TkCheck @('Every running pod has a sidecar', 'empty', '', '15', 'Pods without a sidecar take no part in mesh mutual TLS.', 'check-sidecar-injection restart-injected-deployment', 'tpl', $Tpl_no_sidecar_pods, 'pods')
    Invoke-TkWcheck @('No DestinationRule switches TLS off', 'empty', '', '20', 'A DestinationRule makes callers send plain text (tls.mode DISABLE).', 'get-destination-rule-tls', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{with .spec.trafficPolicy}}{{with .tls}}{{if eq .mode "DISABLE"}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}', 'destinationrules.networking.istio.io')
    Invoke-TkWcheck @('No workload has a non-STRICT exception', 'empty', '', '20', 'These workload-level policies weaken the namespace mode. Check that each one is intended.', 'get-peer-authentication', 'tpl', '{{range .items}}{{if .spec.selector}}{{$n := .metadata.name}}{{with .spec.mtls}}{{if ne .mode "STRICT"}}{{$n}} ({{.mode}}){{"\n"}}{{end}}{{end}}{{range $p, $m := .spec.portLevelMtls}}{{if ne $m.mode "STRICT"}}{{$n}} (port {{$p}}: {{$m.mode}}){{"\n"}}{{end}}{{end}}{{end}}{{end}}', 'peerauthentications.security.istio.io')
    Invoke-TkSection @('2. Controlled connection tests')
    if ($Opt['service']) {
        $Opt['url'] = "http://$($Opt['service']).$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):$($Opt['port'])$($Opt['path'])"
        if ((Test-TkOk @('kn', 'get', 'pod', 'tk-mesh-test', '-o', 'name'))) {
            Invoke-TkCheck @('A caller inside the mesh is answered', 'match', '^[1-5][0-9][0-9]$', '15', 'No HTTP answer for a mesh caller.', 'test-mtls-success diagnose-mtls', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", 'tk-mesh-test', 'GET', "$($Opt['url'])", '', "$($Opt['max-time'])")
        } else {
            Invoke-TkSkip @('A caller inside the mesh is answered', 'no test pod tk-mesh-test (deploy-mesh-test-pod)')
        }
        if ((Test-TkOk @('kn', 'get', 'pod', 'tk-nonmesh-test', '-o', 'name'))) {
            Invoke-TkCheck @('A plain-text caller outside the mesh is refused', 'eq', '000', '15', 'A plain-text caller got an HTTP answer: mutual TLS is NOT enforced for this Service.', 'test-mtls-rejection get-mtls-status', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", 'tk-nonmesh-test', 'GET', "$($Opt['url'])", '', "$($Opt['max-time'])")
        } else {
            Invoke-TkSkip @('A plain-text caller outside the mesh is refused', 'no test pod tk-nonmesh-test (deploy-nonmesh-test-pod)')
        }
    } else {
        Invoke-TkSkip @('Controlled connection tests', 'no --service given')
    }
    Invoke-TkSection @('3. Telemetry (requests seen by the sidecars in the last 5 minutes)')
    if ((Test-TkOk @('fn', 'tk_prom_ready'))) {
        Invoke-TkShow @('Requests per second with mutual TLS', 'fn', 'tk_prom_value', "sum(rate(istio_requests_total{reporter=`"destination`",destination_workload_namespace=`"$(Get-TkVal 'NS')`",connection_security_policy=`"mutual_tls`"}[5m]))")
        Invoke-TkCheck @('No plain-text requests from mesh workloads', 'empty', '', '15', 'Sidecars report requests that arrived WITHOUT mutual TLS (source and requests per second).', 'get-mtls-status diagnose-mtls', 'fn', 'tk_prom', "sum by (source_workload, destination_workload) (rate(istio_requests_total{reporter=`"destination`",destination_workload_namespace=`"$(Get-TkVal 'NS')`",connection_security_policy=`"none`"}[5m])) > 0")
    } else {
        Invoke-TkSkip @('Telemetry', 'Prometheus is not reachable (install-prometheus, or pass a PROMETHEUS_URL in the profile). Missing telemetry is not proof of health.')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
