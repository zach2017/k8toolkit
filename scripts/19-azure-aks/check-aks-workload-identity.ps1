# =============================================================================
# check-aks-workload-identity.ps1 - Check whether Azure workload identity is enabled and which ServiceAccounts use it.
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : read-only
# Help      : .\check-aks-workload-identity.ps1 --help   (or check-aks-workload-identity.bat /?)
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
  check-aks-workload-identity  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Check whether Azure workload identity is enabled and which ServiceAccounts
  use it.

SIMPLE EXPLANATION
  AKS is like renting a fully managed store building from Microsoft: they
  run the manager's office (control plane), you run the departments. This
  script inspects the AKS clusters and tells you PASS or FAIL for each thing
  it looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-aks-workload-identity.sh [OPTIONS]
  Windows       check-aks-workload-identity.bat [OPTIONS]
  PowerShell    .\check-aks-workload-identity.ps1 [OPTIONS]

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
    ./check-aks-workload-identity.sh --resource-group rg-demo --cluster aks-demo
    ./check-aks-workload-identity.sh --resource-group rg-demo --cluster aks-demo --output json
  Windows
    check-aks-workload-identity.bat --resource-group rg-demo --cluster aks-demo
    check-aks-workload-identity.bat --resource-group rg-demo --cluster aks-demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  az aks show --resource-group=<resource-group> --name=<cluster> --query oidcIssuerProfile.enabled
  -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  securityProfile.workloadIdentity.enabled -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query oidcIssuerProfile.issuerUrl
  -o tsv
  kubectl get deployments --namespace=kube-system --selector=azure-workload-identity.io/system=true
  -o go-template=<fields>
  kubectl get serviceaccounts --all-namespaces -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Read-only: nothing in Azure or in the cluster is changed.

REQUIRED DEPENDENCIES
  az, kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version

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
  get-aks-oidc-issuer, get-aks-managed-identity, check-keyvault-integration,
  get-service-accounts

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
Initialize-Tk @{ Name = 'check-aks-workload-identity'; Purpose = 'Check whether Azure workload identity is enabled and which ServiceAccounts use it.'; Deps = 'az kubectl' } $TkHelp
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

$Tpl_ready_lines = (@'
{{range .items}}{{.metadata.name}}: {{or .status.readyReplicas .status.numberReady 0}} ready{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_wi_accounts = (@'
{{range .items}}{{$n := .metadata.name}}{{$ns := .metadata.namespace}}{{with .metadata.annotations}}{{with index . "azure.workload.identity/client-id"}}{{$ns}}/{{$n}}: client-id {{.}}{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkRequire @('resource-group', 'cluster')
    Invoke-TkReport @('AKS workload identity check')
    Invoke-TkField @('Cluster', "$($Opt['resource-group'])/$($Opt['cluster'])")
    Invoke-TkWcheck @('The OIDC issuer is enabled', 'eq', 'true', '8', 'Workload identity needs the cluster''s OIDC issuer.', 'get-aks-oidc-issuer', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'oidcIssuerProfile.enabled', '-o', 'tsv')
    Invoke-TkWcheck @('Workload identity is enabled', 'eq', 'true', '8', 'The workload identity add-on is off. Pods cannot exchange their ServiceAccount token for an Azure token.', 'get-aks-addons', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'securityProfile.workloadIdentity.enabled', '-o', 'tsv')
    Invoke-TkShow @('Issuer URL', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'oidcIssuerProfile.issuerUrl', '-o', 'tsv')
    Invoke-TkSection @("In the cluster (context $(Get-TkVal 'CTX'))")
    Invoke-TkEvidence @('Workload identity webhook', 'ktpl', $Tpl_ready_lines, 'get', 'deployments', '--namespace=kube-system', '--selector=azure-workload-identity.io/system=true')
    Invoke-TkEvidence @('ServiceAccounts linked to an Azure identity', 'ktpl', $Tpl_wi_accounts, 'get', 'serviceaccounts', '--all-namespaces')
    Invoke-TkInfoline @('A pod uses workload identity when its ServiceAccount carries the annotation azure.workload.identity/client-id AND the pod has the label azure.workload.identity/use: ''true''.')
    Invoke-TkInfoline @('The Azure side (a federated credential on the managed identity) is created by your platform team; this toolkit does not create identities or role assignments.')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
