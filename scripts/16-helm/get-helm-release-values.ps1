# =============================================================================
# get-helm-release-values.ps1 - Print the values a release was installed with; password-like values are hidden.
#
# Category  : 16-helm (Helm)
# Operation : read-only
# Help      : .\get-helm-release-values.ps1 --help   (or get-helm-release-values.bat /?)
#
# Generated from registry/16-helm.yaml by tools/generate.py.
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
  get-helm-release-values  (version 1.0.0, category 16-helm)

PURPOSE
  Print the values a release was installed with; password-like values are
  hidden.

SIMPLE EXPLANATION
  Helm is like a store setup package: one box that contains the shelves, the
  signs and the instructions, installed in one go. This script reads the
  current Helm releases and shows them, so you can see what exists and how
  it is doing.

WHEN TO USE
  - You want to see the current Helm releases.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-helm-release-values.sh --release VALUE [OPTIONS]
  Windows       get-helm-release-values.bat --release VALUE [OPTIONS]
  PowerShell    .\get-helm-release-values.ps1 --release VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --release VALUE       Helm release name

OPTIONAL ARGUMENTS
  --all                 Include the chart defaults, not only your overrides
  --revision VALUE      Values of this revision instead of the current one
  --show-secrets        Print password-like values instead of hiding them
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
    ./get-helm-release-values.sh --namespace demo --release demo-release
    ./get-helm-release-values.sh --namespace keycloak --release keycloak --all --output-file ./output/keycloak-values.yaml
  Windows
    get-helm-release-values.bat --namespace demo --release demo-release
    get-helm-release-values.bat --namespace keycloak --release keycloak --all --output-file .\output/keycloak-values.yaml

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  helm get values <release> --namespace=<ns> [--all] [--revision=<revision>]

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Lines whose key looks like a password, secret, token or key are shown as
  ***. The masking is a safety net; charts can use unusual names, so still
  review before sharing.
  Good practice: keep passwords out of values entirely and reference an
  existing Secret instead (the toolkit's charts do).

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get secrets in the namespace (Helm release records)

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.

RELATED SCRIPTS
  get-helm-default-values, get-helm-release-manifest, upgrade-helm-chart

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
  docs/12-Helm-Command-Reference.md
  https://helm.sh/docs/
  https://helm.sh/docs/topics/charts/
  https://helm.sh/docs/chart_best_practices/
  https://helm.sh/docs/faq/troubleshooting/
============================================================
'@
Initialize-Tk @{ Name = 'get-helm-release-values'; Purpose = 'Print the values a release was installed with; password-like values are hidden.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'release' 'value' '' 'k8sname' 1 'Helm release name'
Add-TkArg 'all' 'flag' '' '' 0 'Include the chart defaults, not only your overrides'
Add-TkArg 'revision' 'value' '' 'posint' 0 'Values of this revision instead of the current one'
Add-TkArg 'show-secrets' 'flag' '' '' 0 'Print password-like values instead of hiding them'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $a = @('h', 'get', 'values', "$($Opt['release'])", "--namespace=$(Get-TkVal 'NS')")
    if ($Opt['all']) { $a += '--all' }
    if ($Opt['revision']) { $a += "--revision=$($Opt['revision'])" }
    Invoke-TkPrintMasked $a
}

Start-Tk { Invoke-Main }
