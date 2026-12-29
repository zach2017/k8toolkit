# =============================================================================
# generate-istio-report.ps1 - Write a report of the service mesh - control plane, gateways, injected namespaces, routes and security policies.
#
# Category  : 44-reporting (Reports)
# Operation : read-only
# Help      : .\generate-istio-report.ps1 --help   (or generate-istio-report.bat /?)
#
# Generated from registry/44-reporting.yaml by tools/generate.py.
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
  generate-istio-report  (version 1.0.0, category 44-reporting)

PURPOSE
  Write a report of the service mesh - control plane, gateways, injected
  namespaces, routes and security policies.

SIMPLE EXPLANATION
  A report is like the end-of-day summary for the manager: the important
  numbers on one page. This script collects information about the reports
  and writes a report you can save or share.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-istio-report.sh [OPTIONS]
  Windows       generate-istio-report.bat [OPTIONS]
  PowerShell    .\generate-istio-report.ps1 [OPTIONS]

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
    ./generate-istio-report.sh --output-file ./reports/istio.md
    ./generate-istio-report.sh --output html --output-file ./reports/istio.html
  Windows
    generate-istio-report.bat --output-file .\reports/istio.md
    generate-istio-report.bat --output html --output-file .\reports/istio.html

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployments --all-namespaces --selector=app=istiod -o go-template=<fields>
  kubectl get namespaces -o go-template=<fields>
  kubectl get gateways.networking.istio.io --all-namespaces -o go-template=<fields>
  kubectl get virtualservices.networking.istio.io --all-namespaces -o go-template=<fields>
  kubectl get peerauthentications.security.istio.io --all-namespaces -o go-template=<fields>
  kubectl get authorizationpolicies.security.istio.io --all-namespaces -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Save it: --output html --output-file ./reports/NAME.html (the folder must
  exist).
  The report names objects (workloads, hosts, images) but holds no Secret
  values. Treat it as internal all the same.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list deployments
  get, list namespaces
  get, list gateways
  get, list virtualservices
  get, list peerauthentications
  get, list authorizationpolicies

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
  get-istio-status, diagnose-istio, generate-mtls-report,
  generate-authorization-report, generate-network-report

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
  docs/10-Script-Reference.md
  https://kubernetes.io/docs/reference/kubectl/quick-reference/
  https://prometheus.io/docs/prometheus/latest/querying/basics/
============================================================
'@
Initialize-Tk @{ Name = 'generate-istio-report'; Purpose = 'Write a report of the service mesh - control plane, gateways, injected namespaces, routes and security policies.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('Istio report')
    Invoke-TkField @('Generated', "$(Get-TkVal 'NOW')")
    Invoke-TkShow @('Installation', 'fn', 'tk_component_state', 'istio')
    Invoke-TkEvidence @('Control plane (namespace/name, ready, images)', 'ctpl', '{{range .items}}{{.metadata.namespace}}/{{.metadata.name}}  ready {{or .status.readyReplicas 0}}/{{or .spec.replicas 0}}  {{range .spec.template.spec.containers}}{{.image}} {{end}}{{"\n"}}{{end}}', 'deployments', '--all-namespaces', '--selector=app=istiod')
    Invoke-TkEvidence @('Namespaces with sidecar injection', 'ctpl', '{{range .items}}{{$n := .metadata.name}}{{with .metadata.labels}}{{if or (eq (or (index . "istio-injection") "") "enabled") (index . "istio.io/rev")}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}', 'namespaces')
    Invoke-TkStat @('Gateways', 'gateways', 'count', 'k', 'get', 'gateways.networking.istio.io', '--all-namespaces', '-o', 'name')
    Invoke-TkStat @('VirtualServices', 'virtualServices', 'count', 'k', 'get', 'virtualservices.networking.istio.io', '--all-namespaces', '-o', 'name')
    Invoke-TkStat @('DestinationRules', 'destinationRules', 'count', 'k', 'get', 'destinationrules.networking.istio.io', '--all-namespaces', '-o', 'name')
    Invoke-TkStat @('PeerAuthentications', 'peerAuthentications', 'count', 'k', 'get', 'peerauthentications.security.istio.io', '--all-namespaces', '-o', 'name')
    Invoke-TkStat @('RequestAuthentications', 'requestAuthentications', 'count', 'k', 'get', 'requestauthentications.security.istio.io', '--all-namespaces', '-o', 'name')
    Invoke-TkStat @('AuthorizationPolicies', 'authorizationPolicies', 'count', 'k', 'get', 'authorizationpolicies.security.istio.io', '--all-namespaces', '-o', 'name')
    Invoke-TkEvidence @('Gateways (namespace/name: hosts, ports)', 'ctpl', '{{range .items}}{{$n := printf "%s/%s" .metadata.namespace .metadata.name}}{{range .spec.servers}}{{$n}}: {{range .hosts}}{{.}} {{end}}port {{.port.number}} {{.port.protocol}}{{"\n"}}{{end}}{{end}}', 'gateways.networking.istio.io', '--all-namespaces')
    Invoke-TkEvidence @('Routes (namespace/name: hosts)', 'ctpl', '{{range .items}}{{.metadata.namespace}}/{{.metadata.name}}: {{range .spec.hosts}}{{.}} {{end}}{{"\n"}}{{end}}', 'virtualservices.networking.istio.io', '--all-namespaces')
    Invoke-TkEvidence @('Mutual TLS rules (namespace/name: mode)', 'ctpl', '{{range .items}}{{.metadata.namespace}}/{{.metadata.name}}: {{with .spec.mtls}}{{.mode}}{{else}}(inherits){{end}}{{"\n"}}{{end}}', 'peerauthentications.security.istio.io', '--all-namespaces')
    Invoke-TkEvidence @('Authorization policies (namespace/name: action)', 'ctpl', '{{range .items}}{{.metadata.namespace}}/{{.metadata.name}}: {{or .spec.action "ALLOW"}}{{if not .spec.rules}} (no rules){{end}}{{"\n"}}{{end}}', 'authorizationpolicies.security.istio.io', '--all-namespaces')
    Invoke-TkCheck @('istiod has ready replicas', 'match', '^[1-9]', '15', 'No istiod replica is ready.', 'diagnose-istio', 'ctpl', '{{range .items}}{{or .status.readyReplicas 0}}{{"\n"}}{{end}}', 'deployments', '--all-namespaces', '--selector=app=istiod')
    Invoke-TkCheck @('No host is claimed by two routes', 'empty', '', '17', 'Route conflicts.', 'check-route-conflicts', 'fn', 'tk_route_conflicts')
    Invoke-TkCheck @('Every route is attached to a Gateway that serves its host', 'empty', '', '8', 'Ignored routes.', 'check-gateway-routes', 'fn', 'tk_route_gateway_problems')
    Invoke-TkCheck @('Every route points at a Service with ready endpoints', 'empty', '', '15', 'Routes without a healthy backend.', 'check-gateway-backends', 'fn', 'tk_route_backend_problems')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
