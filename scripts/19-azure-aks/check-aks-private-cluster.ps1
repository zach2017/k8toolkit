# =============================================================================
# check-aks-private-cluster.ps1 - Show whether an AKS cluster is private and check that its API address resolves and is reachable from here.
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : local (no cluster change)
# Help      : .\check-aks-private-cluster.ps1 --help   (or check-aks-private-cluster.bat /?)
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
  check-aks-private-cluster  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Show whether an AKS cluster is private and check that its API address
  resolves and is reachable from here.

SIMPLE EXPLANATION
  AKS is like renting a fully managed store building from Microsoft: they
  run the manager's office (control plane), you run the departments. This
  script inspects the AKS clusters and tells you PASS or FAIL for each thing
  it looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-aks-private-cluster.sh [OPTIONS]
  Windows       check-aks-private-cluster.bat [OPTIONS]
  PowerShell    .\check-aks-private-cluster.ps1 [OPTIONS]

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
    ./check-aks-private-cluster.sh --resource-group rg-demo --cluster aks-demo
    ./check-aks-private-cluster.sh --resource-group rg-demo --cluster aks-demo --output json
  Windows
    check-aks-private-cluster.bat --resource-group rg-demo --cluster aks-demo
    check-aks-private-cluster.bat --resource-group rg-demo --cluster aks-demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  apiServerAccessProfile.enablePrivateCluster -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query fqdn -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query privateFqdn -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  apiServerAccessProfile.privateDnsZone -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  apiServerAccessProfile.enablePrivateClusterPublicFqdn -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  apiServerAccessProfile.authorizedIpRanges -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query networkProfile.outboundType
  -o tsv

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Read-only: nothing in Azure or in the cluster is changed.

REQUIRED DEPENDENCIES
  az, curl

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): az, curl not found on PATH.
  - Authentication failure (exit 10): the Azure CLI is not signed in.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-azure-login; then azure-login if the session expired.

RELATED SCRIPTS
  check-aks-connectivity, get-aks-network-profile, check-public-services,
  check-cluster-connectivity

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
Initialize-Tk @{ Name = 'check-aks-private-cluster'; Purpose = 'Show whether an AKS cluster is private and check that its API address resolves and is reachable from here.'; Deps = 'az curl' } $TkHelp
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
    Invoke-TkLreport @('AKS private cluster check')
    Invoke-TkField @('Cluster', "$($Opt['resource-group'])/$($Opt['cluster'])")
    Invoke-TkShow @('Private cluster', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'apiServerAccessProfile.enablePrivateCluster', '-o', 'tsv')
    Invoke-TkShow @('Public address (FQDN)', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'fqdn', '-o', 'tsv')
    Invoke-TkShow @('Private address (FQDN)', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'privateFqdn', '-o', 'tsv')
    Invoke-TkShow @('Private DNS zone', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'apiServerAccessProfile.privateDnsZone', '-o', 'tsv')
    Invoke-TkShow @('Public FQDN for the private cluster', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'apiServerAccessProfile.enablePrivateClusterPublicFqdn', '-o', 'tsv')
    Invoke-TkShow @('Authorized IP ranges (public clusters)', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'apiServerAccessProfile.authorizedIpRanges', '-o', 'tsv')
    Invoke-TkShow @('Outbound type', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'networkProfile.outboundType', '-o', 'tsv')
    Invoke-TkWcheck @('The API server of your current kubectl context is reachable from this computer', 'ok', '', '4', 'No connection. A private cluster''s API server only has a private IP address: connect through VPN, ExpressRoute, a peered network or a jump host, and make sure the private DNS zone resolves from where you are. ''az aks command invoke'' can run single commands without network access.', 'check-aks-connectivity check-cluster-connectivity', 'fn', 'tk_api_tcp_check')
    Invoke-TkSection @('What private means')
    Invoke-TkInfoline @('A private cluster has no public API address. The name resolves only through the private DNS zone linked to its virtual network.')
    Invoke-TkInfoline @('Workloads can still be public: a LoadBalancer Service gets a public IP unless it is marked internal (check-public-services).')
    Invoke-TkInfoline @('In a private cluster with restricted outbound traffic, images and charts must come from reachable registries (see docs/35-Air-Gapped-Installation.md).')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
