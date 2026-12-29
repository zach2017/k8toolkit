# =============================================================================
# check-registry-access.ps1 - Check that a container registry answers on its /v2/ endpoint.
#
# Category  : 00-prerequisites (Prerequisites and Environment)
# Operation : local (no cluster change)
# Help      : .\check-registry-access.ps1 --help   (or check-registry-access.bat /?)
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
  check-registry-access  (version 1.0.0, category 00-prerequisites)

PURPOSE
  Check that a container registry answers on its /v2/ endpoint.

SIMPLE EXPLANATION
  A registry is like the central warehouse where the sealed boxes (images)
  are kept until a store orders them. This script inspects the registries
  and tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-registry-access.sh [OPTIONS]
  Windows       check-registry-access.bat [OPTIONS]
  PowerShell    .\check-registry-access.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --registry-host VALUE Registry host, for example localhost:5001 or
                        myregistry.azurecr.io [default: profile
                        REGISTRY_HOST]
  --scheme VALUE        Use http only for a local registry such as
                        localhost:5001 [default: https]
  --cacert VALUE        CA certificate used to verify HTTPS (PEM)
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
    ./check-registry-access.sh
    ./check-registry-access.sh --output json
    ./check-registry-access.sh --registry-host localhost:5001 --scheme http
    ./check-registry-access.sh --registry-host myregistry.azurecr.io
  Windows
    check-registry-access.bat
    check-registry-access.bat --output json
    check-registry-access.bat --registry-host localhost:5001 --scheme http
    check-registry-access.bat --registry-host myregistry.azurecr.io

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  curl -sS -o <devnull> -m 15 -w %{http_code} [--cacert=<cacert>] <scheme>://<registry-host>/v2/

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  This proves that this computer can reach the registry. The cluster nodes
  may use a different network path: see check-kind-registry and
  check-aks-acr-integration.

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
  check-kind-registry, check-acr-access, check-internal-registry,
  get-image-pull-errors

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
Initialize-Tk @{ Name = 'check-registry-access'; Purpose = 'Check that a container registry answers on its /v2/ endpoint.'; Deps = 'curl' } $TkHelp
Add-TkArg 'registry-host' 'value' '@CFG:REGISTRY_HOST' 'str' 0 'Registry host, for example localhost:5001 or myregistry.azurecr.io'
Add-TkArg 'scheme' 'value' 'https' 'enum:https,http' 0 'Use http only for a local registry such as localhost:5001'
Add-TkArg 'cacert' 'value' '' 'file' 0 'CA certificate used to verify HTTPS (PEM)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkRequire @('registry-host')
    Invoke-TkLreport @('Registry access check')
    Invoke-TkField @('Registry', "$($Opt['scheme'])://$($Opt['registry-host'])")
    $a = @('The registry answers on /v2/', 'match', '^(200|401)$', '11', 'No registry answered. 200 means open access, 401 means ''sign in first'' - both prove that a registry is there.', 'check-kind-registry login-acr', 'x', 'curl', '-sS', '-o', "$(Get-TkVal 'DEVNULL')", '-m', '15', '-w', '%{http_code}')
    if ($Opt['cacert']) { $a += "--cacert=$($Opt['cacert'])" }
    $a += "$($Opt['scheme'])://$($Opt['registry-host'])/v2/"
    Invoke-TkCheck $a
    if ("$($Opt['scheme'])" -ceq 'http') {
        Invoke-TkNote @('Plain HTTP registries must be configured as insecure registries in the container runtime of every node.')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
