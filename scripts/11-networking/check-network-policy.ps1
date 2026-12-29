# =============================================================================
# check-network-policy.ps1 - Check which NetworkPolicies exist in a namespace, whether a default-deny is in place and which policies select one pod.
#
# Category  : 11-networking (Networking and Connectivity)
# Operation : read-only
# Help      : .\check-network-policy.ps1 --help   (or check-network-policy.bat /?)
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
  check-network-policy  (version 1.0.0, category 11-networking)

PURPOSE
  Check which NetworkPolicies exist in a namespace, whether a default-deny
  is in place and which policies select one pod.

SIMPLE EXPLANATION
  A NetworkPolicy is like a staff-only sign on a door: it says who may walk
  through and who may not. This script inspects the network policies and
  tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-network-policy.sh [OPTIONS]
  Windows       check-network-policy.bat [OPTIONS]
  PowerShell    .\check-network-policy.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --pod VALUE           Show the policies that select this pod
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
    ./check-network-policy.sh --namespace demo
    ./check-network-policy.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q
    ./check-network-policy.sh --namespace demo --output json
  Windows
    check-network-policy.bat --namespace demo
    check-network-policy.bat --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q
    check-network-policy.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get networkpolicies -o go-template=<fields>
  kubectl get networkpolicies,pods -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list networkpolicies
  get, list networkpolicies,pods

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
  get-network-policies, create-network-policy, check-pod-connectivity,
  check-network-isolation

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
Initialize-Tk @{ Name = 'check-network-policy'; Purpose = 'Check which NetworkPolicies exist in a namespace, whether a default-deny is in place and which policies select one pod.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'pod' 'value' '' 'k8sname' 0 'Show the policies that select this pod'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_names = (@'
{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_netpol_lines = (@'
{{range .items}}{{.metadata.name}}: pods {{if .spec.podSelector.matchLabels}}{{range $k, $v := .spec.podSelector.matchLabels}}{{$k}}={{$v}} {{end}}{{else}}(all) {{end}}types {{range .spec.policyTypes}}{{.}} {{end}}ingress-rules={{len (or .spec.ingress (slice "" 0 0))}} egress-rules={{len (or .spec.egress (slice "" 0 0))}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_default_deny_ingress = (@'
{{range .items}}{{if and (not .spec.podSelector.matchLabels) (not .spec.podSelector.matchExpressions) (not .spec.ingress)}}{{range .spec.policyTypes}}{{if eq . "Ingress"}}x{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_default_deny_egress = (@'
{{range .items}}{{if and (not .spec.podSelector.matchLabels) (not .spec.podSelector.matchExpressions) (not .spec.egress)}}{{range .spec.policyTypes}}{{if eq . "Egress"}}x{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('NetworkPolicy check')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkStat @('NetworkPolicies in the namespace', 'network_policies', 'count', 'tpl', $Tpl_names, 'networkpolicies')
    Invoke-TkEvidence @('Policies', 'tpl', $Tpl_netpol_lines, 'networkpolicies')
    Invoke-TkWcheck @('A default-deny policy for incoming traffic exists', 'nonempty', '', '8', 'Without a default-deny policy every pod in the namespace accepts connections from the whole cluster. This is normal for a demo, not for production.', 'create-network-policy create-network-policy', 'tpl', $Tpl_default_deny_ingress, 'networkpolicies')
    Invoke-TkShow @('Default-deny for outgoing traffic (x = present)', 'tpl', $Tpl_default_deny_egress, 'networkpolicies')
    if ($Opt['pod']) {
        Invoke-TkField @('Pod', "$($Opt['pod'])")
        Invoke-TkEvidence @("Policies whose pod selector matches pod '$($Opt['pod'])' (label selectors with matchExpressions are not evaluated)", 'tpl', "{{`$pod := `"`"}}{{range .items}}{{if and (eq .kind `"Pod`") (eq .metadata.name `"$($Opt['pod'])`")}}{{`$pod = .}}{{end}}{{end}}{{if `$pod}}{{range `$np := .items}}{{if eq `$np.kind `"NetworkPolicy`"}}{{`$match := true}}{{range `$k, `$v := `$np.spec.podSelector.matchLabels}}{{`$have := `"`"}}{{with `$pod.metadata.labels}}{{`$have = index . `$k}}{{end}}{{if ne (printf `"%v`" `$have) `$v}}{{`$match = false}}{{end}}{{end}}{{if `$match}}{{`$np.metadata.name}}: types {{range `$np.spec.policyTypes}}{{.}} {{end}}{{if `$np.spec.podSelector.matchExpressions}}(also has matchExpressions - check by hand){{end}}{{`"\n`"}}{{end}}{{end}}{{end}}{{else}}pod not found{{`"\n`"}}{{end}}", 'networkpolicies,pods')
        Invoke-TkInfoline @('A pod selected by no policy accepts all traffic. A pod selected by at least one Ingress policy accepts only what some policy allows.')
    }
    Invoke-TkInfoline @('Enforcement depends on the network plugin. Test the real behaviour with check-pod-connectivity or check-network-isolation.')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
