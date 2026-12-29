# =============================================================================
# generate-aks-report.ps1 - Produce one report about an AKS cluster (Azure settings, add-ons, identity, network and the view from kubectl).
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : read-only
# Help      : .\generate-aks-report.ps1 --help   (or generate-aks-report.bat /?)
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
  generate-aks-report  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Produce one report about an AKS cluster (Azure settings, add-ons,
  identity, network and the view from kubectl).

SIMPLE EXPLANATION
  A report is like the end-of-day summary for the manager: the important
  numbers on one page. This script collects information about the reports
  and writes a report you can save or share.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-aks-report.sh [OPTIONS]
  Windows       generate-aks-report.bat [OPTIONS]
  PowerShell    .\generate-aks-report.ps1 [OPTIONS]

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
    ./generate-aks-report.sh --resource-group rg-demo --cluster aks-demo
    ./generate-aks-report.sh --resource-group rg-demo --cluster aks-demo --output html --output-file ./output/aks-report.html
    ./generate-aks-report.sh --subscription Development --resource-group rg-demo --cluster aks-demo --output json
  Windows
    generate-aks-report.bat --resource-group rg-demo --cluster aks-demo
    generate-aks-report.bat --resource-group rg-demo --cluster aks-demo --output html --output-file .\output/aks-report.html
    generate-aks-report.bat --subscription Development --resource-group rg-demo --cluster aks-demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  az account show --query name -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query provisioningState -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query powerState.code -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query location -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query kubernetesVersion -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query sku.tier -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  autoUpgradeProfile.upgradeChannel -o tsv
  az aks nodepool list --resource-group=<resource-group> --cluster-name=<cluster> --query
  [].[name,mode,vmSize,count,enableAutoScaling,minCount,maxCount,orchestratorVersion] -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  apiServerAccessProfile.enablePrivateCluster -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query aadProfile.managed -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query aadProfile.enableAzureRbac
  -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query disableLocalAccounts -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  networkProfile.networkPlugin -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  networkProfile.networkPolicy -o tsv
  ... and 9 more command(s); use --debug to see them all.

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Read-only: nothing in Azure or in the cluster is changed.
  Sign in first with azure-login. 'UNKNOWN - sign-in required' in a report
  means the Azure CLI has no valid session.
  The kubectl part uses your CURRENT context. Make sure it points at the
  same cluster (get-current-context).

REQUIRED DEPENDENCIES
  az, kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get on the non-resource URL /readyz
  get, list services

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
  get-aks-cluster-info, get-aks-addons, generate-cluster-report,
  generate-security-report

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
Initialize-Tk @{ Name = 'generate-aks-report'; Purpose = 'Produce one report about an AKS cluster (Azure settings, add-ons, identity, network and the view from kubectl).'; Deps = 'az kubectl' } $TkHelp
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

$Tpl_names = (@'
{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_lb_services = (@'
{{range .items}}{{if eq .spec.type "LoadBalancer"}}{{.metadata.namespace}}/{{.metadata.name}}: {{range .status.loadBalancer.ingress}}{{or .ip .hostname}} {{end}}{{with .metadata.annotations}}{{if eq (printf "%v" (index . "service.beta.kubernetes.io/azure-load-balancer-internal")) "true"}}(internal){{else}}(public){{end}}{{else}}(public){{end}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkRequire @('resource-group', 'cluster')
    Invoke-TkReport @('AKS cluster report')
    Invoke-TkField @('Cluster', "$($Opt['resource-group'])/$($Opt['cluster'])")
    Invoke-TkShow @('Subscription', 'az', 'account', 'show', '--query', 'name', '-o', 'tsv')
    Invoke-TkSection @('Cluster')
    Invoke-TkCheck @('Azure reports the cluster as Succeeded', 'eq', 'Succeeded', '15', 'The last Azure operation did not succeed.', 'get-aks-diagnostics', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'provisioningState', '-o', 'tsv')
    Invoke-TkCheck @('The cluster is powered on', 'eq', 'Running', '15', 'The cluster is stopped.', 'get-aks-cluster-info', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'powerState.code', '-o', 'tsv')
    Invoke-TkShow @('Region', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'location', '-o', 'tsv')
    Invoke-TkShow @('Kubernetes version', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'kubernetesVersion', '-o', 'tsv')
    Invoke-TkShow @('Pricing tier', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'sku.tier', '-o', 'tsv')
    Invoke-TkShow @('Upgrade channel', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'autoUpgradeProfile.upgradeChannel', '-o', 'tsv')
    Invoke-TkSection @('Node pools')
    Invoke-TkEvidence @('name, mode, VM size, nodes, autoscale, min, max, version', 'az', 'aks', 'nodepool', 'list', "--resource-group=$($Opt['resource-group'])", "--cluster-name=$($Opt['cluster'])", '--query', '[].[name,mode,vmSize,count,enableAutoScaling,minCount,maxCount,orchestratorVersion]', '-o', 'tsv')
    Invoke-TkSection @('Access')
    Invoke-TkShow @('Private cluster', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'apiServerAccessProfile.enablePrivateCluster', '-o', 'tsv')
    Invoke-TkShow @('Microsoft Entra ID integration', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'aadProfile.managed', '-o', 'tsv')
    Invoke-TkShow @('Azure RBAC for Kubernetes', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'aadProfile.enableAzureRbac', '-o', 'tsv')
    Invoke-TkWcheck @('Local accounts are disabled', 'eq', 'true', '8', 'A local administrator certificate can be fetched with --admin, bypassing Entra ID sign-in.', 'check-aks-azure-rbac', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'disableLocalAccounts', '-o', 'tsv')
    Invoke-TkSection @('Network')
    Invoke-TkShow @('Network plugin', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'networkProfile.networkPlugin', '-o', 'tsv')
    Invoke-TkWcheck @('A network policy engine is configured', 'nonempty', '', '8', 'NetworkPolicy objects are not enforced on this cluster.', 'get-aks-network-profile check-network-policy', 'grepv', '^none$', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'networkProfile.networkPolicy', '-o', 'tsv')
    Invoke-TkShow @('Outbound type', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'networkProfile.outboundType', '-o', 'tsv')
    Invoke-TkSection @('Identity')
    Invoke-TkShow @('OIDC issuer enabled', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'oidcIssuerProfile.enabled', '-o', 'tsv')
    Invoke-TkShow @('Workload identity enabled', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'securityProfile.workloadIdentity.enabled', '-o', 'tsv')
    Invoke-TkSection @('Managed components')
    Invoke-TkShow @('Istio add-on', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'serviceMeshProfile.mode', '-o', 'tsv')
    Invoke-TkShow @('KEDA add-on', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'workloadAutoScalerProfile.keda.enabled', '-o', 'tsv')
    Invoke-TkShow @('Managed Prometheus', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'azureMonitorProfile.metrics.enabled', '-o', 'tsv')
    Invoke-TkShow @('Key Vault secrets provider', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'addonProfiles.azureKeyvaultSecretsProvider.enabled', '-o', 'tsv')
    Invoke-TkSection @("From kubectl (context $(Get-TkVal 'CTX'))")
    Invoke-TkCheck @('The API server answers', 'ok', '', '4', 'kubectl could not reach the cluster with the current context.', 'check-aks-connectivity get-aks-credentials', 'k', 'get', '--raw=/readyz')
    Invoke-TkStat @('Nodes', 'nodes', 'count', 'ctpl', $Tpl_names, 'nodes')
    Invoke-TkStat @('Namespaces', 'namespaces', 'count', 'ctpl', $Tpl_names, 'namespaces')
    Invoke-TkShow @('Istio', 'fn', 'tk_component_state', 'istio')
    Invoke-TkShow @('KEDA', 'fn', 'tk_component_state', 'keda')
    Invoke-TkShow @('Keycloak', 'fn', 'tk_component_state', 'keycloak')
    Invoke-TkShow @('PostgreSQL', 'fn', 'tk_component_state', 'postgresql')
    Invoke-TkShow @('Monitoring', 'fn', 'tk_component_state', 'monitoring')
    Invoke-TkEvidence @('LoadBalancer Services', 'ctpl', $Tpl_lb_services, 'services', '--all-namespaces')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
