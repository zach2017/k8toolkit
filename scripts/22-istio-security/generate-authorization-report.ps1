# =============================================================================
# generate-authorization-report.ps1 - Write a report of every authentication and authorization object of a namespace (for reviews and audits).
#
# Category  : 22-istio-security (Istio JWT validation and authorization policies)
# Operation : read-only
# Help      : .\generate-authorization-report.ps1 --help   (or generate-authorization-report.bat /?)
#
# Generated from registry/22-istio-security.yaml by tools/generate.py.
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
  generate-authorization-report  (version 1.0.0, category 22-istio-security)

PURPOSE
  Write a report of every authentication and authorization object of a
  namespace (for reviews and audits).

SIMPLE EXPLANATION
  An AuthorizationPolicy is like the rule sheet at a staff door: which badge
  may do what in this department. This script collects information about the
  authorization policies and writes a report you can save or share.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-authorization-report.sh [OPTIONS]
  Windows       generate-authorization-report.bat [OPTIONS]
  PowerShell    .\generate-authorization-report.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --fail-on-warning     Return exit code 20 when warnings are found
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: markdown, html, text, json, yaml, csv
                        (default: profile value, else markdown)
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
    ./generate-authorization-report.sh --namespace demo --output markdown --output-file ./reports/authorization-demo.md
    ./generate-authorization-report.sh --namespace demo --output html --output-file ./reports/authorization-demo.html
  Windows
    generate-authorization-report.bat --namespace demo --output markdown --output-file .\reports/authorization-demo.md
    generate-authorization-report.bat --namespace demo --output html --output-file .\reports/authorization-demo.html

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get peerauthentications.security.istio.io -o go-template=<fields>
  kubectl get requestauthentications.security.istio.io -o go-template=<fields>
  kubectl get authorizationpolicies.security.istio.io -o go-template=<fields>
  kubectl get serviceaccounts -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The report lists configuration as stored in the cluster. It contains no
  secrets and no tokens.
  Mesh-wide policies live in the Istio root namespace (istio-system): run
  the report for that namespace too.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list peerauthentications
  get, list requestauthentications
  get, list authorizationpolicies
  get, list serviceaccounts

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
  get-authorization-policies, check-authorization-policies,
  generate-mtls-report, generate-security-report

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
  docs/17-Istio-Security.md
  https://istio.io/latest/docs/concepts/security/
  https://istio.io/latest/docs/reference/config/security/request_authentication/
  https://istio.io/latest/docs/reference/config/security/authorization-policy/
  https://istio.io/latest/docs/tasks/security/authorization/authz-jwt/
============================================================
'@
Initialize-Tk @{ Name = 'generate-authorization-report'; Purpose = 'Write a report of every authentication and authorization object of a namespace (for reviews and audits).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:markdown,html,text,json,yaml,csv' 0 'Output format: markdown, html, text, json, yaml, csv (default: profile value, else markdown)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('Authorization report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Generated', "$(Get-TkVal 'NOW')")
    Invoke-TkShow @('Mutual TLS mode', 'fn', 'tk_mtls_effective', "$(Get-TkVal 'NS')")
    Invoke-TkStat @('PeerAuthentications', 'peerAuthentications', 'count', 'kn', 'get', 'peerauthentications.security.istio.io', '-o', 'name')
    Invoke-TkStat @('RequestAuthentications', 'requestAuthentications', 'count', 'kn', 'get', 'requestauthentications.security.istio.io', '-o', 'name')
    Invoke-TkStat @('AuthorizationPolicies', 'authorizationPolicies', 'count', 'kn', 'get', 'authorizationpolicies.security.istio.io', '-o', 'name')
    Invoke-TkEvidence @('PeerAuthentications (name, workload, mode, port exceptions)', 'tpl', '{{range .items}}{{.metadata.name}}  workload={{with .spec.selector}}{{range $k, $v := .matchLabels}}{{$v}}{{end}}{{else}}(all){{end}}  mode={{with .spec.mtls}}{{.mode}}{{end}}  ports={{range $p, $m := .spec.portLevelMtls}}{{$p}}:{{$m.mode}} {{end}}{{"\n"}}{{end}}', 'peerauthentications.security.istio.io')
    Invoke-TkEvidence @('RequestAuthentications (name, workload, issuer, audiences)', 'tpl', '{{range .items}}{{.metadata.name}}  workload={{with .spec.selector}}{{range $k, $v := .matchLabels}}{{$v}}{{end}}{{else}}(all){{end}}{{range .spec.jwtRules}}  issuer={{.issuer}}  audiences={{range .audiences}}{{.}} {{end}}{{end}}{{"\n"}}{{end}}', 'requestauthentications.security.istio.io')
    Invoke-TkEvidence @('AuthorizationPolicies (name, action, workload, callers, operations, conditions)', 'tpl', '{{range .items}}{{.metadata.name}}  action={{or .spec.action "ALLOW"}}  workload={{with .spec.selector}}{{range $k, $v := .matchLabels}}{{$v}}{{end}}{{else}}(all){{end}}{{if not .spec.rules}}  (no rules: matches nothing){{end}}{{range .spec.rules}}{{"\n"}}    from:{{range .from}}{{range .source.principals}} {{.}}{{end}}{{range .source.namespaces}} ns:{{.}}{{end}}{{range .source.requestPrincipals}} jwt:{{.}}{{end}}{{end}}  to:{{range .to}}{{range .operation.methods}} {{.}}{{end}}{{range .operation.paths}} {{.}}{{end}}{{range .operation.ports}} port:{{.}}{{end}}{{end}}  when:{{range .when}} {{.key}}={{range .values}}{{.}},{{end}}{{range .notValues}}not:{{.}},{{end}}{{end}}{{end}}{{"\n"}}{{end}}', 'authorizationpolicies.security.istio.io')
    Invoke-TkEvidence @('Service accounts (the workload identities rules can name)', 'tpl', '{{range .items}}{{.metadata.name}} {{end}}', 'serviceaccounts')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
