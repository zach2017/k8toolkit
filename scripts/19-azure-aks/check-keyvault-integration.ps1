# =============================================================================
# check-keyvault-integration.ps1 - Check whether an AKS cluster can use Azure Key Vault through the Secrets Store CSI driver.
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : read-only
# Help      : .\check-keyvault-integration.ps1 --help   (or check-keyvault-integration.bat /?)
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
  check-keyvault-integration  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Check whether an AKS cluster can use Azure Key Vault through the Secrets
  Store CSI driver.

SIMPLE EXPLANATION
  Azure Key Vault is like a bank deposit box outside the store: keys are
  kept there and only lent out when needed. This script inspects the Key
  Vaults and tells you PASS or FAIL for each thing it looked at. It only
  looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-keyvault-integration.sh [OPTIONS]
  Windows       check-keyvault-integration.bat [OPTIONS]
  PowerShell    .\check-keyvault-integration.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --resource-group VALUE
                        Azure resource group [default: profile
                        AZURE_RESOURCE_GROUP]
  --cluster VALUE       AKS cluster name [default: profile
                        AZURE_AKS_CLUSTER]
  --key-vault VALUE     Azure Key Vault name [default: profile
                        AZURE_KEY_VAULT]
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
    ./check-keyvault-integration.sh --resource-group rg-demo --cluster aks-demo --key-vault kv-demo
    ./check-keyvault-integration.sh --resource-group rg-demo --cluster aks-demo --output json
  Windows
    check-keyvault-integration.bat --resource-group rg-demo --cluster aks-demo --key-vault kv-demo
    check-keyvault-integration.bat --resource-group rg-demo --cluster aks-demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  addonProfiles.azureKeyvaultSecretsProvider.enabled -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  addonProfiles.azureKeyvaultSecretsProvider.config.enableSecretRotation -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  securityProfile.workloadIdentity.enabled -o tsv
  az keyvault show --name=<key-vault> --query properties.vaultUri -o tsv
  az keyvault show --name=<key-vault> --query properties.enableRbacAuthorization -o tsv
  az keyvault show --name=<key-vault> --query properties.publicNetworkAccess -o tsv
  kubectl get crd secretproviderclasses.secrets-store.csi.x-k8s.io -o name
  kubectl get daemonsets --namespace=kube-system --selector=app=secrets-store-csi-driver -o
  go-template=<fields>
  kubectl get daemonsets --namespace=kube-system --selector=app=secrets-store-provider-azure -o
  go-template=<fields>
  kubectl get secretproviderclasses.secrets-store.csi.x-k8s.io --all-namespaces -o
  go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Read-only: nothing in Azure or in the cluster is changed.
  Secret values are never read.

REQUIRED DEPENDENCIES
  az, kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list crd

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
  get-azure-keyvault-info, check-aks-workload-identity,
  install-keyvault-csi-provider, install-external-secrets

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
Initialize-Tk @{ Name = 'check-keyvault-integration'; Purpose = 'Check whether an AKS cluster can use Azure Key Vault through the Secrets Store CSI driver.'; Deps = 'az kubectl' } $TkHelp
Add-TkArg 'resource-group' 'value' '@CFG:AZURE_RESOURCE_GROUP' 'azname' 0 'Azure resource group'
Add-TkArg 'cluster' 'value' '@CFG:AZURE_AKS_CLUSTER' 'azname' 0 'AKS cluster name'
Add-TkArg 'key-vault' 'value' '@CFG:AZURE_KEY_VAULT' 'azname' 0 'Azure Key Vault name'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'subscription' 'value' '@CFG:AZURE_SUBSCRIPTION_ID' 'str' 0 'Azure subscription name or ID'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_ready_lines = (@'
{{range .items}}{{.metadata.name}}: {{or .status.readyReplicas .status.numberReady 0}} ready{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_spc_lines = (@'
{{range .items}}{{.metadata.namespace}}/{{.metadata.name}}: provider {{.spec.provider}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkRequire @('resource-group', 'cluster')
    Invoke-TkReport @('Azure Key Vault integration check')
    Invoke-TkField @('Cluster', "$($Opt['resource-group'])/$($Opt['cluster'])")
    Invoke-TkWcheck @('The Key Vault secrets provider add-on is enabled', 'eq', 'true', '8', 'The add-on azure-keyvault-secrets-provider is not enabled on the cluster. Enabling it is an Azure management operation.', 'get-aks-addons', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'addonProfiles.azureKeyvaultSecretsProvider.enabled', '-o', 'tsv')
    Invoke-TkShow @('Secret rotation enabled', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'addonProfiles.azureKeyvaultSecretsProvider.config.enableSecretRotation', '-o', 'tsv')
    Invoke-TkWcheck @('Workload identity is enabled (recommended way to reach the vault)', 'eq', 'true', '8', 'Without workload identity pods must use the add-on''s own identity, which every pod then shares.', 'check-aks-workload-identity', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'securityProfile.workloadIdentity.enabled', '-o', 'tsv')
    if ($Opt['key-vault']) {
        Invoke-TkField @('Key Vault', "$($Opt['key-vault'])")
        Invoke-TkCheck @('The vault exists and you may see it', 'ok', '', '6', 'The vault was not found, or you have no Reader access to it.', 'get-azure-keyvault-info', 'az', 'keyvault', 'show', "--name=$($Opt['key-vault'])", '--query', 'properties.vaultUri', '-o', 'tsv')
        Invoke-TkShow @('Vault uses Azure RBAC', 'az', 'keyvault', 'show', "--name=$($Opt['key-vault'])", '--query', 'properties.enableRbacAuthorization', '-o', 'tsv')
        Invoke-TkShow @('Vault public network access', 'az', 'keyvault', 'show', "--name=$($Opt['key-vault'])", '--query', 'properties.publicNetworkAccess', '-o', 'tsv')
    }
    Invoke-TkSection @("In the cluster (context $(Get-TkVal 'CTX'))")
    Invoke-TkCheck @('The SecretProviderClass CRD exists', 'ok', '', '6', 'The Secrets Store CSI driver is not installed in the cluster.', 'get-cluster-crds', 'k', 'get', 'crd', 'secretproviderclasses.secrets-store.csi.x-k8s.io', '-o', 'name')
    Invoke-TkEvidence @('CSI driver pods (kube-system)', 'ktpl', $Tpl_ready_lines, 'get', 'daemonsets', '--namespace=kube-system', '--selector=app=secrets-store-csi-driver')
    Invoke-TkEvidence @('Azure provider pods (kube-system)', 'ktpl', $Tpl_ready_lines, 'get', 'daemonsets', '--namespace=kube-system', '--selector=app=secrets-store-provider-azure')
    Invoke-TkEvidence @('SecretProviderClass objects', 'ktpl', $Tpl_spc_lines, 'get', 'secretproviderclasses.secrets-store.csi.x-k8s.io', '--all-namespaces')
    Invoke-TkInfoline @('The identity that reads the vault needs the role ''Key Vault Secrets User'' (RBAC vaults) or a get/list access policy. Role assignments are made by an administrator, not by this toolkit.')
    Invoke-TkInfoline @('Secrets mounted this way live in the pod''s memory file system. They become Kubernetes Secrets only if the SecretProviderClass asks for it (secretObjects).')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
