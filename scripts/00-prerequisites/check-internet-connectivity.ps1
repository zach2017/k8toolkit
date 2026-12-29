# =============================================================================
# check-internet-connectivity.ps1 - Check that this computer can reach the public registries and chart repositories the toolkit uses.
#
# Category  : 00-prerequisites (Prerequisites and Environment)
# Operation : local (no cluster change)
# Help      : .\check-internet-connectivity.ps1 --help   (or check-internet-connectivity.bat /?)
#
# Generated from registry/00-prerequisites.yaml by tools/generate.py.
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
  check-internet-connectivity  (version 1.0.0, category 00-prerequisites)

PURPOSE
  Check that this computer can reach the public registries and chart
  repositories the toolkit uses.

SIMPLE EXPLANATION
  Networking is like the aisles, doors and phone lines of the store: the
  paths people and messages travel. This script inspects the network paths
  and tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-internet-connectivity.sh [OPTIONS]
  Windows       check-internet-connectivity.bat [OPTIONS]
  PowerShell    .\check-internet-connectivity.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --url VALUE           Additional URL to test (repeatable)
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
    ./check-internet-connectivity.sh
    ./check-internet-connectivity.sh --output json
  Windows
    check-internet-connectivity.bat
    check-internet-connectivity.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  curl -sS -o <devnull> -m 15 -w %{http_code} https://registry-1.docker.io/v2/
  curl -sS -o <devnull> -m 15 -w %{http_code} https://quay.io/v2/
  curl -sS -o <devnull> -m 15 -w %{http_code} https://ghcr.io/v2/
  curl -sS -o <devnull> -m 15 -w %{http_code} <repo_url>/index.yaml
  curl -sS -o <devnull> -m 15 -w %{http_code} https://repo.maven.apache.org/maven2/
  curl -sS -o <devnull> -m 15 -w %{http_code} <_>

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Only the HTTP status code is read. Nothing is downloaded or changed.
  Behind a corporate proxy set HTTPS_PROXY (and NO_PROXY) in your shell
  first.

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
  check-registry-access, check-internal-registry,
  check-internal-repositories, list-required-images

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
  docs/03-Tool-Installation.md
  https://kubernetes.io/docs/tasks/tools/
  https://helm.sh/docs/intro/install/
============================================================
'@
Initialize-Tk @{ Name = 'check-internet-connectivity'; Purpose = 'Check that this computer can reach the public registries and chart repositories the toolkit uses.'; Deps = 'curl' } $TkHelp
Add-TkArg 'url' 'multi' '' 'url' 0 'Additional URL to test (repeatable)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('Internet connectivity check')
    if ("$(Get-TkVal 'CFG.PLATFORM')" -ceq 'airgap') {
        Invoke-TkNote @('Profile ''airgap'' is active: public endpoints are expected to be unreachable. Use check-internal-registry and check-internal-repositories instead.')
    }
    Invoke-TkWcheck @('Docker Hub registry (registry-1.docker.io)', 'match', '^(200|301|302|401)$', '11', 'Docker Hub was not reachable. Images such as postgres and eclipse-temurin come from there.', 'check-registry-access', 'x', 'curl', '-sS', '-o', "$(Get-TkVal 'DEVNULL')", '-m', '15', '-w', '%{http_code}', 'https://registry-1.docker.io/v2/')
    Invoke-TkWcheck @('Quay registry (quay.io)', 'match', '^(200|301|302|401)$', '11', 'quay.io was not reachable. The Keycloak image comes from there.', 'check-registry-access', 'x', 'curl', '-sS', '-o', "$(Get-TkVal 'DEVNULL')", '-m', '15', '-w', '%{http_code}', 'https://quay.io/v2/')
    Invoke-TkWcheck @('GitHub Container Registry (ghcr.io)', 'match', '^(200|301|302|401)$', '11', 'ghcr.io was not reachable. KEDA images come from there.', 'check-registry-access', 'x', 'curl', '-sS', '-o', "$(Get-TkVal 'DEVNULL')", '-m', '15', '-w', '%{http_code}', 'https://ghcr.io/v2/')
    Invoke-TkWcheck @('Istio chart repository', 'match', '^(200|301|302)$', '11', 'The Istio Helm repository was not reachable.', 'add-istio-repository', 'x', 'curl', '-sS', '-o', "$(Get-TkVal 'DEVNULL')", '-m', '15', '-w', '%{http_code}', "$(Get-TkVal 'VER.istio.repo_url')/index.yaml")
    Invoke-TkWcheck @('KEDA chart repository', 'match', '^(200|301|302)$', '11', 'The KEDA Helm repository was not reachable.', 'add-keda-repository', 'x', 'curl', '-sS', '-o', "$(Get-TkVal 'DEVNULL')", '-m', '15', '-w', '%{http_code}', "$(Get-TkVal 'VER.keda.repo_url')/index.yaml")
    Invoke-TkWcheck @('Maven Central', 'match', '^(200|301|302)$', '11', 'Maven Central was not reachable. Java builds need it unless INTERNAL_MAVEN_REPO_URL is set.', 'build-java-application', 'x', 'curl', '-sS', '-o', "$(Get-TkVal 'DEVNULL')", '-m', '15', '-w', '%{http_code}', 'https://repo.maven.apache.org/maven2/')
    foreach ($i in (Get-TkItems $Opt['url'])) {
        $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
        Invoke-TkWcheck @("$($i)", 'match', '^[23][0-9][0-9]$|^401$', '11', 'This URL was not reachable.', '', 'x', 'curl', '-sS', '-o', "$(Get-TkVal 'DEVNULL')", '-m', '15', '-w', '%{http_code}', "$($i)")
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
