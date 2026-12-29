# =============================================================================
# get-unrestricted-capabilities.ps1 - List containers that add Linux capabilities, keep the default set, or allow privilege escalation.
#
# Category  : 41-security (Security Checks)
# Operation : read-only
# Help      : .\get-unrestricted-capabilities.ps1 --help   (or get-unrestricted-capabilities.bat /?)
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
  get-unrestricted-capabilities  (version 1.0.0, category 41-security)

PURPOSE
  List containers that add Linux capabilities, keep the default set, or
  allow privilege escalation.

SIMPLE EXPLANATION
  Linux capabilities are individual special powers, such as 'may change
  network settings'. A container starts with a default bundle of them. The
  safe habit is to drop them all and add back only what the program truly
  needs - usually nothing.

WHEN TO USE
  - You want to see the current security settings.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-unrestricted-capabilities.sh [OPTIONS]
  Windows       get-unrestricted-capabilities.bat [OPTIONS]
  PowerShell    .\get-unrestricted-capabilities.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --all-namespaces      Search every namespace
  --selector VALUE      Label selector, for example app=grocery-api
  --watch               Refresh until stopped with Ctrl+C or --timeout
  --interval VALUE      Seconds between refreshes [default: 5]
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, text, json, yaml, csv,
                        markdown, html, native (default: profile value, else
                        table)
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
    ./get-unrestricted-capabilities.sh --namespace demo
    ./get-unrestricted-capabilities.sh --namespace demo --output json
  Windows
    get-unrestricted-capabilities.bat --namespace demo
    get-unrestricted-capabilities.bat --namespace demo --output json

EXPECTED OUTPUT
  A table with one row per item. Columns: NAMESPACE, POD, CONTAINER, ADDED,
  DROPS-ALL, PRIVILEGE-ESCALATION.
  With --output json, yaml, csv, markdown or html the same rows are printed
  in that format.

WHAT IT RUNS
  kubectl get pods [--selector=<selector>] -o go-template=<columns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The 'restricted' Pod Security level requires: drop ALL, add at most
  NET_BIND_SERVICE, and allowPrivilegeEscalation: false.
  Istio sidecars injected without the CNI plugin need NET_ADMIN and NET_RAW
  in their init container.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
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
  get-privileged-pods, get-root-containers, check-pod-security-standards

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
Initialize-Tk @{ Name = 'get-unrestricted-capabilities'; Purpose = 'List containers that add Linux capabilities, keep the default set, or allow privilege escalation.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'all-namespaces' 'flag' '' '' 0 'Search every namespace'
Add-TkArg 'selector' 'value' '' 'selector' 0 'Label selector, for example app=grocery-api'
Add-TkArg 'watch' 'flag' '' '' 0 'Refresh until stopped with Ctrl+C or --timeout'
Add-TkArg 'interval' 'value' '5' 'posint' 0 'Seconds between refreshes'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html,native' 0 'Output format: table, text, json, yaml, csv, markdown, html, native (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_rows = (@'
{{range $p := .items}}{{range .spec.initContainers}}{{$dropAll := false}}{{range .securityContext.capabilities.drop}}{{if eq . "ALL"}}{{$dropAll = true}}{{end}}{{end}}{{$esc := printf "%v" .securityContext.allowPrivilegeEscalation}}{{if or (not $dropAll) .securityContext.capabilities.add (ne $esc "false")}}{{$p.metadata.namespace}}{{"\t"}}{{$p.metadata.name}}{{"\t"}}{{.name}}{{"\t"}}{{range .securityContext.capabilities.add}}{{.}} {{end}}{{"\t"}}{{$dropAll}}{{"\t"}}{{if eq $esc "false"}}blocked{{else}}allowed{{end}}{{"\n"}}{{end}}{{end}}{{range .spec.containers}}{{$dropAll := false}}{{range .securityContext.capabilities.drop}}{{if eq . "ALL"}}{{$dropAll = true}}{{end}}{{end}}{{$esc := printf "%v" .securityContext.allowPrivilegeEscalation}}{{if or (not $dropAll) .securityContext.capabilities.add (ne $esc "false")}}{{$p.metadata.namespace}}{{"\t"}}{{$p.metadata.name}}{{"\t"}}{{.name}}{{"\t"}}{{range .securityContext.capabilities.add}}{{.}} {{end}}{{"\t"}}{{$dropAll}}{{"\t"}}{{if eq $esc "false"}}blocked{{else}}allowed{{end}}{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    $a = @('NAMESPACE,POD,CONTAINER,ADDED,DROPS-ALL,PRIVILEGE-ESCALATION', $Tpl_rows, 'pods')
    if ($Opt['selector']) { $a += "--selector=$($Opt['selector'])" }
    Invoke-TkList $a
}

Start-Tk { Invoke-Main }
