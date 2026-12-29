# =============================================================================
# check-aks-connectivity.ps1 - Check every step between this computer and an AKS cluster (Azure sign-in, cluster state, kubeconfig, API server, permissions).
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : read-only
# Help      : .\check-aks-connectivity.ps1 --help   (or check-aks-connectivity.bat /?)
#
# Generated from registry/19-azure-aks.yaml by tools/generate.py.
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
  check-aks-connectivity  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Check every step between this computer and an AKS cluster (Azure sign-in,
  cluster state, kubeconfig, API server, permissions).

SIMPLE EXPLANATION
  AKS is like renting a fully managed store building from Microsoft: they
  run the manager's office (control plane), you run the departments. This
  script inspects the AKS clusters and tells you PASS or FAIL for each thing
  it looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-aks-connectivity.sh [OPTIONS]
  Windows       check-aks-connectivity.bat [OPTIONS]
  PowerShell    .\check-aks-connectivity.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --resource-group VALUE
                        Azure resource group [default: profile
                        AZURE_RESOURCE_GROUP]
  --cluster VALUE       AKS cluster name [default: profile
                        AZURE_AKS_CLUSTER]
  --fail-on-warning     Return exit code 20 when warnings are found
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --subscription VALUE  Azure subscription name or ID [default: profile
                        AZURE_SUBSCRIPTION_ID]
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
    ./check-aks-connectivity.sh --resource-group rg-demo --cluster aks-demo
    ./check-aks-connectivity.sh --resource-group rg-demo --cluster aks-demo --output json
  Windows
    check-aks-connectivity.bat --resource-group rg-demo --cluster aks-demo
    check-aks-connectivity.bat --resource-group rg-demo --cluster aks-demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  az account show --query name -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query powerState.code -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query fqdn -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  apiServerAccessProfile.enablePrivateCluster -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  apiServerAccessProfile.authorizedIpRanges -o tsv
  kubectl get --raw=/version
  kubectl auth can-i list pods

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Read-only: nothing in Azure or in the cluster is changed.
  The steps are ordered: fix the first failing step before looking at later
  ones.

REQUIRED DEPENDENCIES
  az, kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  create selfsubjectaccessreviews / selfsubjectrulesreviews

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): az, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Authentication failure (exit 10): the Azure CLI is not signed in.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-azure-login; then azure-login if the session expired.

RELATED SCRIPTS
  get-aks-credentials, check-aks-private-cluster,
  check-cluster-connectivity, check-aks-azure-rbac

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
  docs/08-Azure-AKS-Guide.md
  https://learn.microsoft.com/azure/aks/
  https://learn.microsoft.com/cli/azure/aks
  https://learn.microsoft.com/azure/aks/concepts-identity
  https://azure.github.io/kubelogin/
============================================================
'@
Initialize-Tk @{ Name = 'check-aks-connectivity'; Purpose = 'Check every step between this computer and an AKS cluster (Azure sign-in, cluster state, kubeconfig, API server, permissions).'; Deps = 'az kubectl' } $TkHelp
Add-TkArg 'resource-group' 'value' '@CFG:AZURE_RESOURCE_GROUP' 'azname' 0 'Azure resource group'
Add-TkArg 'cluster' 'value' '@CFG:AZURE_AKS_CLUSTER' 'azname' 0 'AKS cluster name'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'subscription' 'value' '@CFG:AZURE_SUBSCRIPTION_ID' 'str' 0 'Azure subscription name or ID'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkRequire @('resource-group', 'cluster')
    Invoke-TkReport @('AKS connectivity check')
    Invoke-TkField @('Cluster', "$($Opt['resource-group'])/$($Opt['cluster'])")
    Invoke-TkCheck @('1. The Azure CLI is signed in', 'ok', '', '10', 'No valid Azure session. Run azure-login.', 'azure-login check-azure-login', 'az', 'account', 'show', '--query', 'name', '-o', 'tsv')
    Invoke-TkCheck @('2. Azure knows the cluster and it is running', 'eq', 'Running', '6', 'The cluster was not found in this subscription and resource group, or it is stopped.', 'list-aks-clusters get-aks-cluster-info', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'powerState.code', '-o', 'tsv')
    Invoke-TkShow @('API server address', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'fqdn', '-o', 'tsv')
    Invoke-TkShow @('Private cluster', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'apiServerAccessProfile.enablePrivateCluster', '-o', 'tsv')
    Invoke-TkShow @('Authorized IP ranges', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'apiServerAccessProfile.authorizedIpRanges', '-o', 'tsv')
    Invoke-TkCheck @('3. kubectl has a context for the cluster', 'ok', '', '14', 'Your kubeconfig has no usable current context. Run get-aks-credentials.', 'get-aks-credentials list-contexts', 'fn', 'tk_context_name')
    Invoke-TkCheck @('4. The API server address is reachable from this computer', 'ok', '', '4', 'No connection to the API server. For a private cluster you must be on its network (VPN, jump host, peered network). For a public cluster check the authorized IP ranges and your proxy.', 'check-aks-private-cluster check-internet-connectivity', 'fn', 'tk_api_tcp_check')
    Invoke-TkCheck @('5. The API server accepts your identity', 'ok', '', '10', 'The API server answered but did not accept you. Sign in again (azure-login), then run convert-aks-kubeconfig.', 'convert-aks-kubeconfig check-cluster-access', 'k', 'get', '--raw=/version')
    Invoke-TkWcheck @('6. You may list pods', 'eq', 'yes', '5', 'You are signed in but have no permission to list pods in the current namespace. Ask for a Kubernetes or Azure RBAC role.', 'check-current-user check-aks-azure-rbac', 'k', 'auth', 'can-i', 'list', 'pods')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
