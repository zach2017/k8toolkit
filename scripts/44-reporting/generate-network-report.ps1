# =============================================================================
# generate-network-report.ps1 - Write a report of a namespace's network set-up - Services, endpoints, policies, mesh routes and gateways.
#
# Category  : 44-reporting (Reports)
# Operation : read-only
# Help      : .\generate-network-report.ps1 --help   (or generate-network-report.bat /?)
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
  generate-network-report  (version 1.0.0, category 44-reporting)

PURPOSE
  Write a report of a namespace's network set-up - Services, endpoints,
  policies, mesh routes and gateways.

SIMPLE EXPLANATION
  A report is like the end-of-day summary for the manager: the important
  numbers on one page. This script collects information about the reports
  and writes a report you can save or share.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-network-report.sh [OPTIONS]
  Windows       generate-network-report.bat [OPTIONS]
  PowerShell    .\generate-network-report.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./generate-network-report.sh --namespace demo --output-file ./reports/network-demo.md
    ./generate-network-report.sh --namespace demo --output html --output-file ./reports/network-demo.html
  Windows
    generate-network-report.bat --namespace demo --output-file .\reports/network-demo.md
    generate-network-report.bat --namespace demo --output html --output-file .\reports/network-demo.html

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get services -o go-template=<fields>
  kubectl get endpointslices -o go-template=<fields>
  kubectl get networkpolicies -o go-template=<fields>
  kubectl get customresourcedefinition virtualservices.networking.istio.io -o name
  kubectl get virtualservices.networking.istio.io -o go-template=<fields>
  kubectl get destinationrules.networking.istio.io -o go-template=<fields>
  kubectl get gateways.networking.istio.io --all-namespaces -o go-template=<fields>
  kubectl get pods -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Save it: --output html --output-file ./reports/NAME.html (the folder must
  exist).
  A namespace without any NetworkPolicy allows every connection in and out
  (Istio policies may still restrict HTTP).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list services
  get, list endpointslices
  get, list networkpolicies
  get, list customresourcedefinition
  get, list virtualservices
  get, list destinationrules
  get, list gateways
  get, list pods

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
  diagnose-network, diagnose-service, get-network-policies,
  get-virtual-services, generate-istio-report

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
Initialize-Tk @{ Name = 'generate-network-report'; Purpose = 'Write a report of a namespace''s network set-up - Services, endpoints, policies, mesh routes and gateways.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_svc_rows = (@'
{{range .items}}{{.metadata.name}}  {{.spec.type}}  {{range .spec.ports}}{{.name}}:{{.port}} {{end}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_no_sidecar = (@'
{{range .items}}{{if eq .status.phase "Running"}}{{$n := .metadata.name}}{{$has := false}}{{range .spec.containers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{range .spec.initContainers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{if not $has}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Network report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Generated', "$(Get-TkVal 'NOW')")
    Invoke-TkStat @('Services', 'services', 'count', 'kn', 'get', 'services', '-o', 'name')
    Invoke-TkStat @('EndpointSlices', 'endpointSlices', 'count', 'kn', 'get', 'endpointslices', '-o', 'name')
    Invoke-TkStat @('NetworkPolicies', 'networkPolicies', 'count', 'kn', 'get', 'networkpolicies', '-o', 'name')
    Invoke-TkStat @('Ingresses', 'ingresses', 'count', 'kn', 'get', 'ingresses', '-o', 'name')
    Invoke-TkEvidence @('Services (name, type, ports)', 'tpl', $Tpl_svc_rows, 'services')
    Invoke-TkEvidence @('Services and their selectors', 'tpl', '{{range .items}}{{.metadata.name}}: {{range $k, $v := .spec.selector}}{{$k}}={{$v}} {{end}}{{"\n"}}{{end}}', 'services')
    Invoke-TkCheck @('Every Service with a selector has a ready endpoint', 'empty', '', '15', 'Services nobody answers behind (service: ready addresses).', 'diagnose-service', 'tpl', '{{range .items}}{{$svc := index .metadata.labels "kubernetes.io/service-name"}}{{$ready := 0}}{{range .endpoints}}{{if .conditions.ready}}{{$ready = 1}}{{end}}{{end}}{{if eq $ready 0}}{{$svc}}{{"\n"}}{{end}}{{end}}', 'endpointslices')
    Invoke-TkEvidence @('NetworkPolicies (name: pods selected, policy types)', 'tpl', '{{range .items}}{{.metadata.name}}: {{with .spec.podSelector.matchLabels}}{{range $k, $v := .}}{{$k}}={{$v}} {{end}}{{else}}all pods {{end}}| {{range .spec.policyTypes}}{{.}} {{end}}{{"\n"}}{{end}}', 'networkpolicies')
    Invoke-TkShow @('Mutual TLS mode', 'fn', 'tk_mtls_effective', "$(Get-TkVal 'NS')")
    if ((Test-TkOk @('k', 'get', 'customresourcedefinition', 'virtualservices.networking.istio.io', '-o', 'name'))) {
        Invoke-TkEvidence @('Mesh routes (VirtualService: hosts | gateways)', 'tpl', '{{range .items}}{{.metadata.name}}: {{range .spec.hosts}}{{.}} {{end}}| {{range .spec.gateways}}{{.}} {{end}}{{"\n"}}{{end}}', 'virtualservices.networking.istio.io')
        Invoke-TkEvidence @('DestinationRules (name: host, subsets)', 'tpl', '{{range .items}}{{.metadata.name}}: {{.spec.host}}{{range .spec.subsets}} {{.name}}{{end}}{{"\n"}}{{end}}', 'destinationrules.networking.istio.io')
        Invoke-TkEvidence @('Gateways in the cluster (namespace/name: hosts)', 'ctpl', '{{range .items}}{{.metadata.namespace}}/{{.metadata.name}}: {{range .spec.servers}}{{range .hosts}}{{.}} {{end}}{{end}}{{"\n"}}{{end}}', 'gateways.networking.istio.io', '--all-namespaces')
        Invoke-TkWcheck @('Every running pod has a sidecar', 'empty', '', '20', 'Pods outside the mesh.', 'verify-sidecars', 'tpl', $Tpl_no_sidecar, 'pods')
    } else {
        Invoke-TkSkip @('Mesh routes', 'Istio is not installed in this cluster.')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
