# =============================================================================
# get-aks-cluster-version.ps1 - Show the Kubernetes version of the control plane and of every node pool.
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : local (no cluster change)
# Help      : .\get-aks-cluster-version.ps1 --help   (or get-aks-cluster-version.bat /?)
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
  get-aks-cluster-version  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Show the Kubernetes version of the control plane and of every node pool.

SIMPLE EXPLANATION
  AKS is like renting a fully managed store building from Microsoft: they
  run the manager's office (control plane), you run the departments. This
  script reads the current AKS clusters and shows them, so you can see what
  exists and how it is doing.

WHEN TO USE
  - You want to see the current AKS clusters.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-aks-cluster-version.sh [OPTIONS]
  Windows       get-aks-cluster-version.bat [OPTIONS]
  PowerShell    .\get-aks-cluster-version.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --resource-group VALUE
                        Azure resource group [default: profile
                        AZURE_RESOURCE_GROUP]
  --cluster VALUE       AKS cluster name [default: profile
                        AZURE_AKS_CLUSTER]
  --fail-on-warning     Return exit code 20 when warnings are found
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
    ./get-aks-cluster-version.sh --resource-group rg-demo --cluster aks-demo
    ./get-aks-cluster-version.sh --resource-group rg-demo --cluster aks-demo --output json
  Windows
    get-aks-cluster-version.bat --resource-group rg-demo --cluster aks-demo
    get-aks-cluster-version.bat --resource-group rg-demo --cluster aks-demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  az aks show --resource-group=<resource-group> --name=<cluster> --query kubernetesVersion -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query currentKubernetesVersion -o
  tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  autoUpgradeProfile.upgradeChannel -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  autoUpgradeProfile.nodeOsUpgradeChannel -o tsv
  az aks nodepool list --resource-group=<resource-group> --cluster-name=<cluster> --query
  [].[name,orchestratorVersion,nodeImageVersion] -o tsv

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Read-only: nothing in Azure or in the cluster is changed.

REQUIRED DEPENDENCIES
  az

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): az not found on PATH.
  - Authentication failure (exit 10): the Azure CLI is not signed in.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-azure-login; then azure-login if the session expired.

RELATED SCRIPTS
  get-aks-upgrade-versions, get-cluster-version,
  check-version-compatibility, get-node-versions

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
Initialize-Tk @{ Name = 'get-aks-cluster-version'; Purpose = 'Show the Kubernetes version of the control plane and of every node pool.'; Deps = 'az' } $TkHelp
Add-TkArg 'resource-group' 'value' '@CFG:AZURE_RESOURCE_GROUP' 'azname' 0 'Azure resource group'
Add-TkArg 'cluster' 'value' '@CFG:AZURE_AKS_CLUSTER' 'azname' 0 'AKS cluster name'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'subscription' 'value' '@CFG:AZURE_SUBSCRIPTION_ID' 'str' 0 'Azure subscription name or ID'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkRequire @('resource-group', 'cluster')
    Invoke-TkLreport @('AKS versions')
    Invoke-TkField @('Cluster', "$($Opt['resource-group'])/$($Opt['cluster'])")
    Invoke-TkShow @('Control plane (requested)', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'kubernetesVersion', '-o', 'tsv')
    Invoke-TkShow @('Control plane (running)', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'currentKubernetesVersion', '-o', 'tsv')
    Invoke-TkShow @('Automatic upgrade channel', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'autoUpgradeProfile.upgradeChannel', '-o', 'tsv')
    Invoke-TkShow @('Node OS upgrade channel', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'autoUpgradeProfile.nodeOsUpgradeChannel', '-o', 'tsv')
    Invoke-TkEvidence @('Node pools (name, Kubernetes version, node image)', 'az', 'aks', 'nodepool', 'list', "--resource-group=$($Opt['resource-group'])", "--cluster-name=$($Opt['cluster'])", '--query', '[].[name,orchestratorVersion,nodeImageVersion]', '-o', 'tsv')
    Invoke-TkInfoline @("This toolkit targets Kubernetes $(Get-TkVal 'VER.kubernetes.target') and was written for $(Get-TkVal 'VER.kubernetes.min') to $(Get-TkVal 'VER.kubernetes.max'). See check-version-compatibility.")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
