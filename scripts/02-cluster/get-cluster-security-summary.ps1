# =============================================================================
# get-cluster-security-summary.ps1 - Summarise cluster-wide security settings that can be read through the API.
#
# Category  : 02-cluster (Cluster Management)
# Operation : read-only
# Help      : .\get-cluster-security-summary.ps1 --help   (or get-cluster-security-summary.bat /?)
#
# Generated from registry/02-cluster.yaml by tools/generate.py.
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
  get-cluster-security-summary  (version 1.0.0, category 02-cluster)

PURPOSE
  Summarise cluster-wide security settings that can be read through the API.

SIMPLE EXPLANATION
  Security checks are like the evening walk-through of the store: are the
  doors locked, is the safe closed, is anyone where they should not be? This
  script reads the current security settings and shows them, so you can see
  what exists and how it is doing.

WHEN TO USE
  - You want to see the current security settings.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-cluster-security-summary.sh [OPTIONS]
  Windows       get-cluster-security-summary.bat [OPTIONS]
  PowerShell    .\get-cluster-security-summary.ps1 [OPTIONS]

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
    ./get-cluster-security-summary.sh
    ./get-cluster-security-summary.sh --output json
  Windows
    get-cluster-security-summary.bat
    get-cluster-security-summary.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get namespaces -o go-template=<fields>
  kubectl get clusterrolebindings -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  System namespaces (kube-system and similar) legitimately run privileged
  and host-network pods.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list namespaces
  get, list clusterrolebindings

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
  generate-security-report, check-pod-security-standards,
  get-privileged-pods, check-public-services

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
  docs/02-Kubernetes-Basics.md
  https://kubernetes.io/docs/concepts/overview/components/
  https://kubernetes.io/docs/tasks/debug/debug-cluster/
  https://kubernetes.io/docs/reference/using-api/health-checks/
============================================================
'@
Initialize-Tk @{ Name = 'get-cluster-security-summary'; Purpose = 'Summarise cluster-wide security settings that can be read through the API.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_one_per_item = (@'
{{range .items}}x{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Cluster security summary')
    Invoke-TkEvidence @('Pod Security Admission level per namespace (enforce label)', 'ctpl', '{{range .items}}{{.metadata.name}}: {{with .metadata.labels}}{{or (index . "pod-security.kubernetes.io/enforce") "(none - privileged allowed)"}}{{else}}(none - privileged allowed){{end}}{{"\n"}}{{end}}', 'namespaces')
    Invoke-TkEvidence @('Subjects bound to cluster-admin', 'ctpl', '{{range .items}}{{if eq .roleRef.name "cluster-admin"}}{{$b := .metadata.name}}{{range .subjects}}{{$b}}: {{.kind}} {{.name}}{{"\n"}}{{end}}{{end}}{{end}}', 'clusterrolebindings')
    Invoke-TkStat @('Privileged containers', 'privilegedContainers', 'count', 'ctpl', '{{range $p := .items}}{{range .spec.containers}}{{with .securityContext}}{{if .privileged}}x{{"\n"}}{{end}}{{end}}{{end}}{{end}}', 'pods', '--all-namespaces')
    Invoke-TkStat @('Pods using the host network', 'hostNetworkPods', 'count', 'ctpl', '{{range .items}}{{if .spec.hostNetwork}}x{{"\n"}}{{end}}{{end}}', 'pods', '--all-namespaces')
    Invoke-TkStat @('NetworkPolicies', 'networkPolicies', 'count', 'ctpl', $Tpl_one_per_item, 'networkpolicies', '--all-namespaces')
    Invoke-TkStat @('Services of type LoadBalancer or NodePort', 'exposedServices', 'count', 'ctpl', '{{range .items}}{{if or (eq .spec.type "LoadBalancer") (eq .spec.type "NodePort")}}x{{"\n"}}{{end}}{{end}}', 'services', '--all-namespaces')
    Invoke-TkShow @('Istio (mesh mTLS and authorization)', 'fn', 'tk_component_state', 'istio')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
