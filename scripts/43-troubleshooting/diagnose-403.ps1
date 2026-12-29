# =============================================================================
# diagnose-403.ps1 - Diagnose an HTTP 403 (Forbidden) answer - the caller is known but not allowed.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-403.ps1 --help   (or diagnose-403.bat /?)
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
  diagnose-403  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose an HTTP 403 (Forbidden) answer - the caller is known but not
  allowed.

SIMPLE EXPLANATION
  An HTTP status code is the short note a receptionist hands back. This
  script reads the building's rules to find out who wrote the note and why.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-403.sh [OPTIONS]
  Windows       diagnose-403.bat [OPTIONS]
  PowerShell    .\diagnose-403.ps1 [OPTIONS]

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
    ./diagnose-403.sh --namespace demo
    ./diagnose-403.sh --namespace demo --output markdown
  Windows
    diagnose-403.bat --namespace demo
    diagnose-403.bat --namespace demo --output markdown

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get authorizationpolicies.security.istio.io -o go-template=<fields>
  kubectl get pods -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A 403 with the body 'RBAC: access denied' comes from an Istio
  AuthorizationPolicy. A 403 with a JSON body comes from the application (a
  missing role).
  Find the deciding policy in the sidecar's log of the SERVER pod:
  get-istio-proxy-logs --search rbac_access_denied shows
  'rbac_access_denied_matched_policy[NAME]' (or [none] when no ALLOW rule
  matched). For application 403s decode the token (decode-jwt) and compare
  its roles with what the application demands.
  The script reads configuration and state; it sends no request. To
  reproduce the answer use test-gateway-route or check-http-endpoint.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list authorizationpolicies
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
  test-authorization-policy, check-authorization-policies,
  get-istio-proxy-logs, diagnose-network, diagnose-service,
  diagnose-istio-gateway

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
Initialize-Tk @{ Name = 'diagnose-403'; Purpose = 'Diagnose an HTTP 403 (Forbidden) answer - the caller is known but not allowed.'; Deps = 'kubectl' } $TkHelp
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
    Invoke-TkReport @('HTTP 403 diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkInfoline @('A 403 with the body ''RBAC: access denied'' comes from an Istio AuthorizationPolicy. A 403 with a JSON body comes from the application (a missing role).')
    Invoke-TkEvidence @('AuthorizationPolicies in the namespace (name: action, selector)', 'tpl', '{{range .items}}{{.metadata.name}}: {{or .spec.action "ALLOW"}}{{with .spec.selector}} for {{range $k, $v := .matchLabels}}{{$k}}={{$v}} {{end}}{{end}}{{if not .spec.rules}} (no rules){{end}}{{"\n"}}{{end}}', 'authorizationpolicies.security.istio.io')
    Invoke-TkWcheck @('No ''allow nothing'' policy is in force', 'empty', '', '20', 'An ALLOW policy without rules denies everything that no other ALLOW policy permits (the toolkit''s default-deny). Every caller then needs its own ALLOW rule.', 'check-authorization-policies generate-authorization-report', 'tpl', '{{range .items}}{{if and (not .spec.rules) (or (not .spec.action) (eq .spec.action "ALLOW"))}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}', 'authorizationpolicies.security.istio.io')
    Invoke-TkEvidence @('DENY policies', 'tpl', '{{range .items}}{{if eq .spec.action "DENY"}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}', 'authorizationpolicies.security.istio.io')
    Invoke-TkShow @('Mutual TLS mode (rules on service accounts need mutual TLS to know the caller)', 'fn', 'tk_mtls_effective', "$(Get-TkVal 'NS')")
    Invoke-TkWcheck @('Every pod has a sidecar (a caller without one has no identity)', 'empty', '', '20', 'Callers without a sidecar are anonymous to the mesh: rules that name a service account or namespace never match them.', 'verify-sidecars', 'tpl', $Tpl_no_sidecar, 'pods')
    Invoke-TkInfoline @('Next: Find the deciding policy in the sidecar''s log of the SERVER pod: get-istio-proxy-logs --search rbac_access_denied shows ''rbac_access_denied_matched_policy[NAME]'' (or [none] when no ALLOW rule matched). For application 403s decode the token (decode-jwt) and compare its roles with what the application demands.')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
