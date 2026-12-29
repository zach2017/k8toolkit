# =============================================================================
# check-prerequisites.ps1 - Check the required tools, their versions and (optionally) access to the cluster.
#
# Category  : 00-prerequisites (Prerequisites and Environment)
# Operation : local (no cluster change)
# Help      : .\check-prerequisites.ps1 --help   (or check-prerequisites.bat /?)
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
  check-prerequisites  (version 1.0.0, category 00-prerequisites)

PURPOSE
  Check the required tools, their versions and (optionally) access to the
  cluster.

SIMPLE EXPLANATION
  Before a grocery store can open, the lights, the tills and the scales must
  work. Prerequisites are the tools this toolkit needs before it can do
  anything. This script inspects the required tools and tells you PASS or
  FAIL for each thing it looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-prerequisites.sh [OPTIONS]
  Windows       check-prerequisites.bat [OPTIONS]
  PowerShell    .\check-prerequisites.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --with-cluster        Also check that the cluster answers
  --for VALUE           Which feature set to check [default: core]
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
    ./check-prerequisites.sh
    ./check-prerequisites.sh --output json
    ./check-prerequisites.sh --with-cluster --context kind-demo-cluster
    ./check-prerequisites.sh --for all --output json
  Windows
    check-prerequisites.bat
    check-prerequisites.bat --output json
    check-prerequisites.bat --with-cluster --context kind-demo-cluster
    check-prerequisites.bat --for all --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get --raw=/readyz

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).
  Optional: kubectl.

REQUIRED PERMISSIONS
  None, unless --with-cluster is used: then get on the non-resource URL
  /readyz and /version.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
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
  get-tool-versions, check-cluster-access, generate-prerequisite-report,
  install-local-tool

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
Initialize-Tk @{ Name = 'check-prerequisites'; Purpose = 'Check the required tools, their versions and (optionally) access to the cluster.'; Deps = '' } $TkHelp
Add-TkArg 'with-cluster' 'flag' '' '' 0 'Also check that the cluster answers'
Add-TkArg 'for' 'value' 'core' 'enum:core,java,aks,istio,all' 0 'Which feature set to check'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('Prerequisite check')
    Invoke-TkField @('Operating system', "$(Get-TkVal 'CFG.PLATFORM') profile")
    Invoke-TkShow @('System', 'fn', 'tk_os_info', 'pretty')
    Invoke-TkCheck @('Operating system and CPU are supported', 'ok', '', '16', 'This combination was not tested. Supported: Linux, macOS and Windows on amd64 or arm64.', 'check-operating-system', 'fn', 'tk_os_info', 'supported')
    Invoke-TkSection @('Required tools')
    Invoke-TkCheck @('kubectl is installed and new enough', 'ok', '', '3', 'kubectl is missing or too old. Every cluster script needs it.', 'check-kubectl install-local-tool', 'fn', 'tk_tool_at_least', 'kubectl')
    Invoke-TkCheck @('Helm is installed and new enough', 'ok', '', '3', 'Helm is missing or too old. Installations need it.', 'check-helm install-local-tool', 'fn', 'tk_tool_at_least', 'helm')
    Invoke-TkCheck @('curl is installed', 'ok', '', '3', 'curl is missing. HTTP checks and the Keycloak scripts need it.', 'check-curl install-local-tool', 'fn', 'tk_tool_at_least', 'curl')
    Invoke-TkCheck @('OpenSSL is installed', 'ok', '', '3', 'OpenSSL is missing. Certificate scripts need it.', 'check-openssl install-local-tool', 'fn', 'tk_tool_at_least', 'openssl')
    Invoke-TkPass @('jq is not needed on PowerShell (JSON is read natively)')
    if (("$($Opt['for'])" -ceq 'java') -or ("$($Opt['for'])" -ceq 'all')) {
        Invoke-TkSection @('Java development')
        Invoke-TkCheck @('Java 25 is installed', 'ok', '', '3', 'A JDK 25 is needed to build the Java applications on this computer (or build inside Docker instead).', 'check-java install-local-tool', 'fn', 'tk_tool_at_least', 'java')
        Invoke-TkWcheck @('Docker is installed', 'ok', '', '3', 'Docker is needed to build container images.', 'check-docker', 'fn', 'tk_tool_at_least', 'docker')
    }
    if (("$($Opt['for'])" -ceq 'aks') -or ("$($Opt['for'])" -ceq 'all')) {
        Invoke-TkSection @('Azure AKS')
        Invoke-TkCheck @('Azure CLI is installed', 'ok', '', '3', 'The AKS scripts need the Azure CLI.', 'check-azure-cli install-local-tool', 'fn', 'tk_tool_at_least', 'az')
        Invoke-TkWcheck @('kubelogin is installed', 'ok', '', '3', 'Needed for AKS clusters with Microsoft Entra ID integration.', 'check-kubelogin', 'fn', 'tk_tool_at_least', 'kubelogin')
    }
    if (("$($Opt['for'])" -ceq 'istio') -or ("$($Opt['for'])" -ceq 'all')) {
        Invoke-TkSection @('Istio')
        Invoke-TkWcheck @('istioctl is installed', 'ok', '', '3', 'istioctl is optional but needed for proxy inspection scripts (get-istio-proxy-status, analyze-istio).', 'check-istioctl', 'fn', 'tk_tool_at_least', 'istioctl')
    }
    Invoke-TkSection @('Resources of this computer')
    Invoke-TkWcheck @('At least 2 GB of memory is free', 'ge', '2048', '15', 'Little free memory. Local clusters and Java builds may fail or be slow.', 'check-available-memory', 'fn', 'tk_mem_available_mb')
    Invoke-TkWcheck @('At least 5 GB of disk space is free', 'ge', '5120', '15', 'Little free disk space. Image builds may fail.', 'check-available-disk', 'fn', 'tk_disk_available_mb', '.')
    if ($Opt['with-cluster']) {
        Invoke-TkSection @('Cluster access')
        Invoke-TkCheck @('The API server answers', 'ok', '', '4', 'The cluster could not be reached with the selected context.', 'check-cluster-access check-kubeconfig', 'k', 'get', '--raw=/readyz')
        Invoke-TkWcheck @('kubectl is within one minor version of the cluster', 'ok', '', '8', 'A larger version difference is not supported by Kubernetes and can cause odd errors.', 'check-version-compatibility', 'fn', 'tk_k8s_skew')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
