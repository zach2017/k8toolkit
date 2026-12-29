# =============================================================================
# check-version-compatibility.ps1 - Check that the installed tools and the cluster fit the pinned, tested versions.
#
# Category  : 00-prerequisites (Prerequisites and Environment)
# Operation : read-only
# Help      : .\check-version-compatibility.ps1 --help   (or check-version-compatibility.bat /?)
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
  check-version-compatibility  (version 1.0.0, category 00-prerequisites)

PURPOSE
  Check that the installed tools and the cluster fit the pinned, tested
  versions.

SIMPLE EXPLANATION
  Before a grocery store can open, the lights, the tills and the scales must
  work. Prerequisites are the tools this toolkit needs before it can do
  anything. This script inspects the required tools and tells you PASS or
  FAIL for each thing it looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-version-compatibility.sh [OPTIONS]
  Windows       check-version-compatibility.bat [OPTIONS]
  PowerShell    .\check-version-compatibility.ps1 [OPTIONS]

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
    ./check-version-compatibility.sh
    ./check-version-compatibility.sh --output json
  Windows
    check-version-compatibility.bat
    check-version-compatibility.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get crd gateways.gateway.networking.k8s.io
  kubectl get crd gateways.gateway.networking.k8s.io -o
  jsonpath={.metadata.annotations.gateway\.networking\.k8s\.io/bundle-version}

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on /version
  get customresourcedefinitions (optional)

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
  get-tool-versions, get-cluster-version, check-istio-prerequisites,
  check-keda-prerequisites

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
Initialize-Tk @{ Name = 'check-version-compatibility'; Purpose = 'Check that the installed tools and the cluster fit the pinned, tested versions.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('Version compatibility check')
    Invoke-TkShow @('Pinned Kubernetes (config/versions.yaml)', 'fn', 'tk_value', 'VER.kubernetes.tested_range')
    Invoke-TkShow @('Cluster version', 'fn', 'tk_k8s_server_version')
    Invoke-TkWcheck @('Cluster version is inside the tested range', 'ok', '', '8', 'The toolkit''s pinned Istio, KEDA and cert-manager versions document support for the tested range only. Other versions may work but were not verified.', 'get-cluster-version', 'fn', 'tk_k8s_in_tested_range')
    Invoke-TkCheck @('kubectl is within one minor version of the cluster', 'ok', '', '8', 'Outside the Kubernetes version skew policy. Install a kubectl that matches the cluster.', 'check-kubectl install-local-tool', 'fn', 'tk_k8s_skew')
    Invoke-TkCheck @('Helm meets the minimum', 'ok', '', '3', 'Helm is missing or older than the minimum.', 'check-helm', 'fn', 'tk_tool_at_least', 'helm')
    Invoke-TkShow @("Helm (pinned $(Get-TkVal 'VER.helm.version'))", 'fn', 'tk_tool_version', 'helm')
    if ((Test-TkOk @('has', 'istioctl'))) {
        Invoke-TkShow @("istioctl (pinned Istio $(Get-TkVal 'VER.istio.version'))", 'fn', 'tk_tool_version', 'istioctl')
    }
    if ((Test-TkOk @('has', 'java'))) {
        Invoke-TkWcheck @('Java is version 25 or newer', 'ok', '', '3', 'The demonstration applications target Java 25.', 'check-java', 'fn', 'tk_tool_at_least', 'java', '25')
    }
    if ((Test-TkOk @('k', 'get', 'crd', 'gateways.gateway.networking.k8s.io'))) {
        Invoke-TkShow @('Gateway API bundle installed', 'k', 'get', 'crd', 'gateways.gateway.networking.k8s.io', '-o', 'jsonpath={.metadata.annotations.gateway\.networking\.k8s\.io/bundle-version}')
        Invoke-TkNote @("Istio $(Get-TkVal 'VER.istio.version') supports Gateway API $(Get-TkVal 'VER.gateway_api.version').")
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
