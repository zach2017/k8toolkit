# =============================================================================
# get-azure-keyvault-info.ps1 - Show the main settings of an Azure Key Vault (never its secrets).
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : local (no cluster change)
# Help      : .\get-azure-keyvault-info.ps1 --help   (or get-azure-keyvault-info.bat /?)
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
  get-azure-keyvault-info  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Show the main settings of an Azure Key Vault (never its secrets).

SIMPLE EXPLANATION
  Azure Key Vault is like a bank deposit box outside the store: keys are
  kept there and only lent out when needed. This script reads the current
  Key Vaults and shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current Key Vaults.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-azure-keyvault-info.sh [OPTIONS]
  Windows       get-azure-keyvault-info.bat [OPTIONS]
  PowerShell    .\get-azure-keyvault-info.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --key-vault VALUE     Azure Key Vault name [default: profile
                        AZURE_KEY_VAULT]
  --subscription VALUE  Azure subscription name or ID [default: profile
                        AZURE_SUBSCRIPTION_ID]
  --output VALUE        Output format: table, json, yaml, csv (default:
                        profile value, else table)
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
    ./get-azure-keyvault-info.sh --key-vault kv-demo
    ./get-azure-keyvault-info.sh --key-vault kv-demo --output json
  Windows
    get-azure-keyvault-info.bat --key-vault kv-demo
    get-azure-keyvault-info.bat --key-vault kv-demo --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  az keyvault show --name=<key-vault> --query
  {name:name,vaultUri:properties.vaultUri,location:location,resourceGroup:resourceGroup,rbacAuthorization:properties.enableRbacAuthorization,softDelete:properties.enableSoftDelete,purgeProtection:properties.enablePurgeProtection,publicAccess:properties.publicNetworkAccess,tenantId:properties.tenantId}

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Read-only: nothing in Azure or in the cluster is changed.
  Only settings are shown. This toolkit never reads or prints the values of
  Key Vault secrets.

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
  check-keyvault-integration, check-aks-workload-identity,
  install-external-secrets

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
Initialize-Tk @{ Name = 'get-azure-keyvault-info'; Purpose = 'Show the main settings of an Azure Key Vault (never its secrets).'; Deps = 'az' } $TkHelp
Add-TkArg 'key-vault' 'value' '@CFG:AZURE_KEY_VAULT' 'azname' 0 'Azure Key Vault name'
Add-TkArg 'subscription' 'value' '@CFG:AZURE_SUBSCRIPTION_ID' 'str' 0 'Azure subscription name or ID'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,json,yaml,csv' 0 'Output format: table, json, yaml, csv (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkRequire @('key-vault')
    Invoke-TkAz @('keyvault', 'show', "--name=$($Opt['key-vault'])", '--query', '{name:name,vaultUri:properties.vaultUri,location:location,resourceGroup:resourceGroup,rbacAuthorization:properties.enableRbacAuthorization,softDelete:properties.enableSoftDelete,purgeProtection:properties.enablePurgeProtection,publicAccess:properties.publicNetworkAccess,tenantId:properties.tenantId}')
}

Start-Tk { Invoke-Main }
