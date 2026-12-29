# =============================================================================
# diagnose-mtls.ps1 - Diagnose mutual TLS problems in a namespace - the mode in force, conflicting rules, and pods outside the mesh.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-mtls.ps1 --help   (or diagnose-mtls.bat /?)
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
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
  diagnose-mtls  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose mutual TLS problems in a namespace - the mode in force,
  conflicting rules, and pods outside the mesh.

SIMPLE EXPLANATION
  Mutual TLS is two people showing each other their ID cards before they
  talk. Problems arise when one side insists (STRICT) and the other has no
  card (no sidecar) or was told not to show it (a DestinationRule).

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-mtls.sh [OPTIONS]
  Windows       diagnose-mtls.bat [OPTIONS]
  PowerShell    .\diagnose-mtls.ps1 [OPTIONS]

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
    ./diagnose-mtls.sh --namespace demo
    ./diagnose-mtls.sh --namespace identity --output markdown
  Windows
    diagnose-mtls.bat --namespace demo
    diagnose-mtls.bat --namespace identity --output markdown

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get peerauthentications.security.istio.io --all-namespaces -o go-template=<fields>
  kubectl get destinationrules.networking.istio.io -o go-template=<fields>
  kubectl get pods -o go-template=<fields>
  kubectl get peerauthentications.security.istio.io -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  This script reads configuration. For proof by real connections run
  verify-mtls, which sends one request from inside and one from outside the
  mesh.
  An HTTP 200 alone proves nothing about encryption; the receiving sidecar's
  report does (check-istio-metrics, connection_security_policy).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list peerauthentications
  get, list destinationrules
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
  get-mtls-status, verify-mtls, test-mtls-success, test-mtls-rejection,
  get-destination-rule-tls, diagnose-503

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
  https://kubernetes.io/docs/tasks/debug/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/
  https://istio.io/latest/docs/ops/common-problems/
  https://keda.sh/docs/latest/troubleshooting/
============================================================
'@
Initialize-Tk @{ Name = 'diagnose-mtls'; Purpose = 'Diagnose mutual TLS problems in a namespace - the mode in force, conflicting rules, and pods outside the mesh.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_no_sidecar = (@'
{{range .items}}{{if eq .status.phase "Running"}}{{$n := .metadata.name}}{{$has := false}}{{range .spec.containers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{range .spec.initContainers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{if not $has}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Mutual TLS diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkShow @('Mode in force and where it comes from', 'fn', 'tk_mtls_effective', "$(Get-TkVal 'NS')")
    Invoke-TkEvidence @('PeerAuthentication objects (namespace/name: mode)', 'ctpl', '{{range .items}}{{.metadata.namespace}}/{{.metadata.name}}: {{with .spec.mtls}}{{.mode}}{{else}}(inherits){{end}}{{with .spec.selector}} for {{range $k, $v := .matchLabels}}{{$k}}={{$v}} {{end}}{{end}}{{"\n"}}{{end}}', 'peerauthentications.security.istio.io', '--all-namespaces')
    Invoke-TkCheck @('No DestinationRule switches mutual TLS off towards a mesh service', 'empty', '', '8', 'These DestinationRules tell clients to send plain text (DISABLE) or one-way TLS (SIMPLE). If the server requires mutual TLS (STRICT), every request fails with 503 and ''connection reset''.', 'get-destination-rule-tls get-destination-rules', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{$h := .spec.host}}{{with .spec.trafficPolicy}}{{with .tls}}{{if or (eq .mode "DISABLE") (eq .mode "SIMPLE")}}{{$n}}: host {{$h}}, mode {{.mode}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}', 'destinationrules.networking.istio.io')
    Invoke-TkWcheck @('Every running pod has a sidecar', 'empty', '', '20', 'Pods without a sidecar cannot speak mutual TLS. Under STRICT they can neither call nor be called by mesh services.', 'verify-sidecars restart-injected-deployment', 'tpl', $Tpl_no_sidecar, 'pods')
    Invoke-TkWcheck @('Port-level exceptions are deliberate', 'empty', '', '20', 'PeerAuthentications with portLevelMtls: these ports accept another mode than the rest (the toolkit opens Keycloak''s 8080 for istiod''s key download).', 'get-peer-authentication', 'tpl', '{{range .items}}{{if .spec.portLevelMtls}}{{.metadata.name}}: {{range $p, $m := .spec.portLevelMtls}}port {{$p}}={{$m.mode}} {{end}}{{"\n"}}{{end}}{{end}}', 'peerauthentications.security.istio.io')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
