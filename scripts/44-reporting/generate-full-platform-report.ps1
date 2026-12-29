# =============================================================================
# generate-full-platform-report.ps1 - Write the complete set of reports as HTML pages with an index - cluster, namespace, network, storage, security, Istio, mutual TLS, Keycloak and KEDA.
#
# Category  : 44-reporting (Reports)
# Operation : read-only
# Help      : .\generate-full-platform-report.ps1 --help   (or generate-full-platform-report.bat /?)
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
  generate-full-platform-report  (version 1.0.0, category 44-reporting)

PURPOSE
  Write the complete set of reports as HTML pages with an index - cluster,
  namespace, network, storage, security, Istio, mutual TLS, Keycloak and
  KEDA.

SIMPLE EXPLANATION
  A report is like the end-of-day summary for the manager: the important
  numbers on one page. This script collects information about the reports
  and writes a report you can save or share.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-full-platform-report.sh [OPTIONS]
  Windows       generate-full-platform-report.bat [OPTIONS]
  PowerShell    .\generate-full-platform-report.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --output-dir VALUE    Folder in which the report folder is created
                        [default: ./reports]
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text (default: profile value, else
                        text)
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
    ./generate-full-platform-report.sh --namespace demo
    ./generate-full-platform-report.sh --namespace demo --output-dir /tmp/reports
  Windows
    generate-full-platform-report.bat --namespace demo
    generate-full-platform-report.bat --namespace demo --output-dir /tmp/reports

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  mkdir -p <dir>
  toolkit script: generate-cluster-health-report --output html --output-file
  <dir>/cluster-health.html [--context=<ctx>]
  toolkit script: generate-namespace-report --namespace <ns> --output html --output-file
  <dir>/namespace.html [--context=<ctx>]
  toolkit script: generate-error-report --namespace <ns> --output html --output-file
  <dir>/errors.html [--context=<ctx>]
  toolkit script: generate-network-report --namespace <ns> --output html --output-file
  <dir>/network.html [--context=<ctx>]
  toolkit script: generate-storage-report --namespace <ns> --output html --output-file
  <dir>/storage.html [--context=<ctx>]
  toolkit script: generate-security-report --output html --output-file <dir>/security.html
  [--context=<ctx>]
  toolkit script: generate-istio-report --output html --output-file <dir>/istio.html
  [--context=<ctx>]
  toolkit script: generate-mtls-report --namespace <ns> --output html --output-file <dir>/mtls.html
  [--context=<ctx>]
  toolkit script: generate-keycloak-report --output html --output-file <dir>/keycloak.html
  [--context=<ctx>]
  toolkit script: generate-keda-report --output html --output-file <dir>/keda.html [--context=<ctx>]

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Each page is a standalone HTML file without scripts or links to the
  internet.
  A report whose component is not installed still gets a page - it shows
  that fact instead of results.
  The report names objects (workloads, hosts, images) but holds no Secret
  values. Treat it as internal all the same.
  Nothing in the cluster is changed.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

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
  generate-cluster-health-report, generate-namespace-report,
  generate-istio-report, generate-keycloak-report, generate-keda-report,
  collect-support-bundle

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
Initialize-Tk @{ Name = 'generate-full-platform-report'; Purpose = 'Write the complete set of reports as HTML pages with an index - cluster, namespace, network, storage, security, Istio, mutual TLS, Keycloak and KEDA.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'output-dir' 'value' './reports' 'path' 0 'Folder in which the report folder is created'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_index = (@'
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Platform report</title>
<style>
body { font-family: system-ui, -apple-system, "Segoe UI", sans-serif; margin: 2rem auto; max-width: 46rem; padding: 0 1rem; line-height: 1.5; color: #1b1f24; }
h1 { font-size: 1.5rem; }
li { margin: 0.35rem 0; }
a { color: #0a5db8; }
.meta { color: #57606a; }
@media (prefers-color-scheme: dark) { body { background: #0d1117; color: #e6edf3; } a { color: #6cb6ff; } .meta { color: #9aa4af; } }
</style>
</head>
<body>
<h1>Platform report</h1>
<p class="meta">Generated %{now} &middot; application namespace <code>%{ns}</code></p>
<p>Each page below is one report, written at the same moment. A page that shows an error message instead of a report means that part of the platform is not installed or could not be read.</p>
<ul>
<li><a href="cluster-health.html">Cluster health</a></li>
<li><a href="namespace.html">Namespace <code>%{ns}</code></a></li>
<li><a href="errors.html">Errors in the namespace</a></li>
<li><a href="network.html">Network</a></li>
<li><a href="storage.html">Storage</a></li>
<li><a href="security.html">Security</a></li>
<li><a href="istio.html">Istio service mesh</a></li>
<li><a href="mtls.html">Mutual TLS</a></li>
<li><a href="keycloak.html">Keycloak</a></li>
<li><a href="keda.html">KEDA autoscaling</a></li>
</ul>
<p class="meta">Made with the Kubernetes Platform Toolkit. These pages work offline and contain no Secret values.</p>
</body>
</html>
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['dir'] = "$($Opt['output-dir'])/platform-report-$(Get-TkVal 'STAMP')"
    if ((Test-TkOk @('fn', 'tk_path_exists', "$($Opt['dir'])"))) {
        Invoke-TkFail @('17', "The folder $($Opt['dir']) already exists.")
    }
    Invoke-TkRunCmd @('mkdir', '-p', "$($Opt['dir'])")
    Invoke-TkNote @("Writing reports into $($Opt['dir']) (read-only; this can take a minute) ...")
    $a = @('generate-cluster-health-report', '--output', 'html', '--output-file', "$($Opt['dir'])/cluster-health.html")
    if ($true) { $a += "--context=$(Get-TkVal 'CTX')" }
    Invoke-TkTrycall $a
    $a = @('generate-namespace-report', '--namespace', "$(Get-TkVal 'NS')", '--output', 'html', '--output-file', "$($Opt['dir'])/namespace.html")
    if ($true) { $a += "--context=$(Get-TkVal 'CTX')" }
    Invoke-TkTrycall $a
    $a = @('generate-error-report', '--namespace', "$(Get-TkVal 'NS')", '--output', 'html', '--output-file', "$($Opt['dir'])/errors.html")
    if ($true) { $a += "--context=$(Get-TkVal 'CTX')" }
    Invoke-TkTrycall $a
    $a = @('generate-network-report', '--namespace', "$(Get-TkVal 'NS')", '--output', 'html', '--output-file', "$($Opt['dir'])/network.html")
    if ($true) { $a += "--context=$(Get-TkVal 'CTX')" }
    Invoke-TkTrycall $a
    $a = @('generate-storage-report', '--namespace', "$(Get-TkVal 'NS')", '--output', 'html', '--output-file', "$($Opt['dir'])/storage.html")
    if ($true) { $a += "--context=$(Get-TkVal 'CTX')" }
    Invoke-TkTrycall $a
    $a = @('generate-security-report', '--output', 'html', '--output-file', "$($Opt['dir'])/security.html")
    if ($true) { $a += "--context=$(Get-TkVal 'CTX')" }
    Invoke-TkTrycall $a
    $a = @('generate-istio-report', '--output', 'html', '--output-file', "$($Opt['dir'])/istio.html")
    if ($true) { $a += "--context=$(Get-TkVal 'CTX')" }
    Invoke-TkTrycall $a
    $a = @('generate-mtls-report', '--namespace', "$(Get-TkVal 'NS')", '--output', 'html', '--output-file', "$($Opt['dir'])/mtls.html")
    if ($true) { $a += "--context=$(Get-TkVal 'CTX')" }
    Invoke-TkTrycall $a
    $a = @('generate-keycloak-report', '--output', 'html', '--output-file', "$($Opt['dir'])/keycloak.html")
    if ($true) { $a += "--context=$(Get-TkVal 'CTX')" }
    Invoke-TkTrycall $a
    $a = @('generate-keda-report', '--output', 'html', '--output-file', "$($Opt['dir'])/keda.html")
    if ($true) { $a += "--context=$(Get-TkVal 'CTX')" }
    Invoke-TkTrycall $a
    $Opt['now'] = "$(Get-TkVal 'NOW')"
    $Opt['ns'] = "$(Get-TkVal 'NS')"
    Invoke-TkRenderTo @("$($Opt['dir'])/index.html", $Tpl_index)
    Invoke-TkNote @("Done. Open $($Opt['dir'])/index.html in a browser (it works offline).")
}

Start-Tk { Invoke-Main }
