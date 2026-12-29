# =============================================================================
# check-internal-repositories.ps1 - Check that charts and Java libraries come from internal sources - settings, files on disk and reachability.
#
# Category  : 47-airgap (Air-Gapped Installation)
# Operation : local (no cluster change)
# Help      : .\check-internal-repositories.ps1 --help   (or check-internal-repositories.bat /?)
#
# Generated from registry/47-airgap.yaml by tools/generate.py.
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
  check-internal-repositories  (version 1.0.0, category 47-airgap)

PURPOSE
  Check that charts and Java libraries come from internal sources -
  settings, files on disk and reachability.

SIMPLE EXPLANATION
  An air-gapped cluster is like a store on an island with no delivery road:
  everything it needs must be packed on a boat in advance. This script
  inspects the offline artifacts and tells you PASS or FAIL for each thing
  it looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-internal-repositories.sh [OPTIONS]
  Windows       check-internal-repositories.bat [OPTIONS]
  PowerShell    .\check-internal-repositories.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --fail-on-warning     Return exit code 20 when warnings are found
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
    ./check-internal-repositories.sh --profile airgap
    ./check-internal-repositories.sh --profile airgap --output json
  Windows
    check-internal-repositories.bat --profile airgap
    check-internal-repositories.bat --profile airgap --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  curl --silent --output <devnull> --max-time 15 --write-out %{http_code} <maven>

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Order used by the install scripts: AIRGAP_CHART_DIR (files on disk), then
  INTERNAL_HELM_OCI, then INTERNAL_HELM_REPO_URL, and only when none is set
  the public repositories.
  Passwords for repositories are not settings of the toolkit: use helm
  registry login and your Maven settings file.
  Behind a proxy list the cluster-internal names in NO_PROXY_LIST (.svc,
  .cluster.local, the API server), or kubectl and helm calls are sent to the
  proxy.

REQUIRED DEPENDENCIES
  curl

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): curl not found on PATH.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.

RELATED SCRIPTS
  check-internal-registry, mirror-helm-charts, download-required-charts,
  display-config, install-offline-components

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
  docs/35-Air-Gapped-Installation.md
  https://helm.sh/docs/topics/registries/
  https://docs.docker.com/reference/cli/docker/image/save/
  https://istio.io/latest/docs/setup/install/helm/
============================================================
'@
Initialize-Tk @{ Name = 'check-internal-repositories'; Purpose = 'Check that charts and Java libraries come from internal sources - settings, files on disk and reachability.'; Deps = 'curl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('Internal repository check')
    Invoke-TkInfoline @("Chart folder (AIRGAP_CHART_DIR): $(Get-TkVal 'CFG.AIRGAP_CHART_DIR')")
    Invoke-TkInfoline @("Internal OCI chart registry (INTERNAL_HELM_OCI): $(Get-TkVal 'CFG.INTERNAL_HELM_OCI')")
    Invoke-TkInfoline @("Internal chart repository (INTERNAL_HELM_REPO_URL): $(Get-TkVal 'CFG.INTERNAL_HELM_REPO_URL')")
    Invoke-TkInfoline @("Internal Maven repository (INTERNAL_MAVEN_REPO_URL): $(Get-TkVal 'CFG.INTERNAL_MAVEN_REPO_URL')")
    Invoke-TkCheck @('Charts have an internal source', 'nonempty', '', '14', 'None of AIRGAP_CHART_DIR, INTERNAL_HELM_OCI and INTERNAL_HELM_REPO_URL is set: the install scripts would try the public chart repositories.', 'display-config mirror-helm-charts', 'fn', 'tk_first_set', "$(Get-TkVal 'CFG.AIRGAP_CHART_DIR')", "$(Get-TkVal 'CFG.INTERNAL_HELM_OCI')", "$(Get-TkVal 'CFG.INTERNAL_HELM_REPO_URL')")
    $Opt['dir'] = "$(Get-TkVal 'CFG.AIRGAP_CHART_DIR')"
    if ($Opt['dir']) {
        Invoke-TkCheck @('The chart folder contains chart archives', 'nonempty', '', '6', "No *.tgz files in $($Opt['dir']).", 'download-required-charts', 'fn', 'tk_dir_files', "$($Opt['dir'])", '*.tgz')
        Invoke-TkShow @('Chart archives in the folder', 'count', 'fn', 'tk_dir_files', "$($Opt['dir'])", '*.tgz')
        Invoke-TkShow @('Charts pinned by this toolkit', 'count', 'fn', 'tk_versions_table', 'charts')
    }
    $Opt['maven'] = "$(Get-TkVal 'CFG.INTERNAL_MAVEN_REPO_URL')"
    if ($Opt['maven']) {
        if ((Test-TkOk @('has', 'curl'))) {
            Invoke-TkWcheck @('The internal Maven repository answers', 'match', '^(200|301|302|401|403)$', '11', "No HTTP answer from $($Opt['maven']). 401 or 403 would be fine here: the repository is reachable and wants a sign-in (your Maven settings file).", 'build-java-application', 'x', 'curl', '--silent', '--output', "$(Get-TkVal 'DEVNULL')", '--max-time', '15', '--write-out', '%{http_code}', "$($Opt['maven'])")
        }
    } else {
        Invoke-TkSkip @('Internal Maven repository', 'INTERNAL_MAVEN_REPO_URL is not set: only needed to build the Java applications inside the restricted network')
    }
    Invoke-TkInfoline @("HTTP proxy (HTTP_PROXY_URL): $(Get-TkVal 'CFG.HTTP_PROXY_URL')")
    Invoke-TkInfoline @("No-proxy list (NO_PROXY_LIST): $(Get-TkVal 'CFG.NO_PROXY_LIST')")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
