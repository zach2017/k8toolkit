# =============================================================================
# check-pod-security-standards.ps1 - Compare the pods of a namespace with the Kubernetes Pod Security Standards (baseline and restricted).
#
# Category  : 41-security (Security Checks)
# Operation : read-only
# Help      : .\check-pod-security-standards.ps1 --help   (or check-pod-security-standards.bat /?)
#
# Generated from registry/41-security.yaml by tools/generate.py.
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
  check-pod-security-standards  (version 1.0.0, category 41-security)

PURPOSE
  Compare the pods of a namespace with the Kubernetes Pod Security Standards
  (baseline and restricted).

SIMPLE EXPLANATION
  The Pod Security Standards are three levels of house rules for pods:
  privileged (anything goes), baseline (no obviously dangerous settings) and
  restricted (current best practice). A namespace can enforce a level with a
  label, and Kubernetes then refuses pods that break the rules.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-pod-security-standards.sh [OPTIONS]
  Windows       check-pod-security-standards.bat [OPTIONS]
  PowerShell    .\check-pod-security-standards.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --level VALUE         Level to test the existing pods against [default:
                        restricted]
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
    ./check-pod-security-standards.sh --namespace demo
    ./check-pod-security-standards.sh --namespace demo --level baseline
    ./check-pod-security-standards.sh --namespace demo --output json --fail-on-warning
  Windows
    check-pod-security-standards.bat --namespace demo
    check-pod-security-standards.bat --namespace demo --level baseline
    check-pod-security-standards.bat --namespace demo --output json --fail-on-warning

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get namespace <ns> -o go-template=<fields>
  kubectl label --dry-run=server --overwrite namespace <ns>
  pod-security.kubernetes.io/enforce=<level>
  kubectl get pods -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The dry run asks the API server to pretend to set the enforce label. Its
  warnings name the pods that would violate the level. Nothing is changed.
  Namespaces with Istio sidecars need the Istio CNI plugin (or ambient mode)
  to meet the restricted level, because the classic init container needs
  NET_ADMIN.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get namespaces
  list pods
  patch namespaces (only for the server-side dry run; without it that check
  is reported as UNKNOWN)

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
  check-namespace-security, get-privileged-pods, get-root-containers,
  label-namespace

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
  docs/32-Security-Best-Practices.md
  https://kubernetes.io/docs/concepts/security/pod-security-standards/
  https://kubernetes.io/docs/concepts/security/pod-security-admission/
  https://kubernetes.io/docs/concepts/security/security-checklist/
============================================================
'@
Initialize-Tk @{ Name = 'check-pod-security-standards'; Purpose = 'Compare the pods of a namespace with the Kubernetes Pod Security Standards (baseline and restricted).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'level' 'value' 'restricted' 'enum:baseline,restricted' 0 'Level to test the existing pods against'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_psa_labels = (@'
{{with .metadata.labels}}enforce={{or (index . "pod-security.kubernetes.io/enforce") "(not set)"}} audit={{or (index . "pod-security.kubernetes.io/audit") "(not set)"}} warn={{or (index . "pod-security.kubernetes.io/warn") "(not set)"}}{{else}}enforce=(not set) audit=(not set) warn=(not set){{end}}
'@) -replace "`r", ''

$Tpl_psa_enforce = (@'
{{with .metadata.labels}}{{with index . "pod-security.kubernetes.io/enforce"}}{{.}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_privileged = (@'
{{range $p := .items}}{{range $p.spec.initContainers}}{{if .securityContext.privileged}}{{$p.metadata.namespace}}/{{$p.metadata.name}}/{{.name}} (init){{"\n"}}{{end}}{{end}}{{range $p.spec.containers}}{{if .securityContext.privileged}}{{$p.metadata.namespace}}/{{$p.metadata.name}}/{{.name}}{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_host_access = (@'
{{range .items}}{{if or .spec.hostNetwork .spec.hostPID .spec.hostIPC}}{{.metadata.namespace}}/{{.metadata.name}}:{{if .spec.hostNetwork}} hostNetwork{{end}}{{if .spec.hostPID}} hostPID{{end}}{{if .spec.hostIPC}} hostIPC{{end}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_host_paths = (@'
{{range $p := .items}}{{range $p.spec.volumes}}{{with .hostPath}}{{$p.metadata.namespace}}/{{$p.metadata.name}}: {{.path}}{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_may_run_as_root = (@'
{{range $p := .items}}{{if ne $p.status.phase "Succeeded"}}{{range $p.spec.containers}}{{$cu := printf "%v" .securityContext.runAsUser}}{{$safe := false}}{{if .securityContext.runAsNonRoot}}{{$safe = true}}{{end}}{{if and (ne $cu "<nil>") (ne $cu "<no value>") (ne $cu "0")}}{{$safe = true}}{{end}}{{if or (eq $cu "<nil>") (eq $cu "<no value>")}}{{if $p.spec.securityContext.runAsNonRoot}}{{$safe = true}}{{end}}{{if $p.spec.securityContext.runAsUser}}{{$safe = true}}{{end}}{{end}}{{if not $safe}}{{$p.metadata.namespace}}/{{$p.metadata.name}}/{{.name}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_priv_escalation = (@'
{{range $p := .items}}{{if ne $p.status.phase "Succeeded"}}{{range $p.spec.containers}}{{if ne (printf "%v" .securityContext.allowPrivilegeEscalation) "false"}}{{$p.metadata.namespace}}/{{$p.metadata.name}}/{{.name}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_added_caps = (@'
{{range $p := .items}}{{range $p.spec.containers}}{{if .securityContext.capabilities.add}}{{$p.metadata.namespace}}/{{$p.metadata.name}}/{{.name}}: {{range .securityContext.capabilities.add}}{{.}} {{end}}{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Pod Security Standards check')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Level tested', "$($Opt['level'])")
    Invoke-TkShow @('Pod Security Admission labels of the namespace', 'ctpl', $Tpl_psa_labels, 'namespace', "$(Get-TkVal 'NS')")
    Invoke-TkWcheck @('The namespace enforces a Pod Security level', 'nonempty', '', '8', 'No ''enforce'' label: any pod, even a privileged one, can be created here. Add one with label-namespace or create-namespace --pod-security.', 'label-namespace create-namespace describe-namespace', 'ctpl', $Tpl_psa_enforce, 'namespace', "$(Get-TkVal 'NS')")
    Invoke-TkSection @('What the API server says (server-side dry run, nothing is changed)')
    Invoke-TkWcheck @("Existing pods satisfy the '$($Opt['level'])' level", 'nomatch', 'violat', '8', 'The API server reports that existing pods would violate this level. The pods are named below.', 'get-privileged-pods get-root-containers get-unrestricted-capabilities', 'witherr', 'k', 'label', '--dry-run=server', '--overwrite', 'namespace', "$(Get-TkVal 'NS')", "pod-security.kubernetes.io/enforce=$($Opt['level'])")
    Invoke-TkSection @('Baseline rules (must never be broken by an application)')
    Invoke-TkCheck @('No privileged containers', 'empty', '', '8', 'Privileged containers have full access to the node.', 'get-privileged-pods', 'tpl', $Tpl_privileged, 'pods')
    Invoke-TkCheck @('No host network, PID or IPC', 'empty', '', '8', 'These pods share namespaces with the node.', 'get-host-network-pods', 'tpl', $Tpl_host_access, 'pods')
    Invoke-TkCheck @('No hostPath volumes', 'empty', '', '8', 'These pods mount folders of the node.', 'get-host-path-volumes', 'tpl', $Tpl_host_paths, 'pods')
    Invoke-TkSection @('Restricted rules (recommended for applications)')
    Invoke-TkWcheck @('Every container is forced to run as non-root', 'empty', '', '8', 'Nothing stops these containers from running as root.', 'get-root-containers', 'tpl', $Tpl_may_run_as_root, 'pods')
    Invoke-TkWcheck @('Privilege escalation is blocked everywhere', 'empty', '', '8', 'allowPrivilegeEscalation is not set to false for these containers.', 'get-unrestricted-capabilities', 'tpl', $Tpl_priv_escalation, 'pods')
    Invoke-TkWcheck @('No container adds capabilities', 'empty', '', '8', 'These containers add Linux capabilities.', 'get-unrestricted-capabilities', 'tpl', $Tpl_added_caps, 'pods')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
