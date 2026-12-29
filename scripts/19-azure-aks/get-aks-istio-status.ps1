# =============================================================================
# get-aks-istio-status.ps1 - Show whether AKS manages Istio on a cluster (the service mesh add-on) and how it is set up.
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : read-only
# Help      : .\get-aks-istio-status.ps1 --help   (or get-aks-istio-status.bat /?)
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
  get-aks-istio-status  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Show whether AKS manages Istio on a cluster (the service mesh add-on) and
  how it is set up.

SIMPLE EXPLANATION
  Istio is like the internal traffic and security system of the store: it
  guides every trolley and checks every badge between departments. This
  script reads the current Istio components and shows them, so you can see
  what exists and how it is doing.

WHEN TO USE
  - You want to see the current Istio components.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-aks-istio-status.sh [OPTIONS]
  Windows       get-aks-istio-status.bat [OPTIONS]
  PowerShell    .\get-aks-istio-status.ps1 [OPTIONS]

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
    ./get-aks-istio-status.sh --resource-group rg-demo --cluster aks-demo
    ./get-aks-istio-status.sh --resource-group rg-demo --cluster aks-demo --output json
  Windows
    get-aks-istio-status.bat --resource-group rg-demo --cluster aks-demo
    get-aks-istio-status.bat --resource-group rg-demo --cluster aks-demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  az aks show --resource-group=<resource-group> --name=<cluster> --query serviceMeshProfile.mode -o
  tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  serviceMeshProfile.istio.revisions -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  serviceMeshProfile.istio.components.ingressGateways[].[mode,enabled] -o tsv
  kubectl get deployments --namespace=aks-istio-system -o go-template=<fields>
  kubectl get deployments --namespace=aks-istio-ingress -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Read-only: nothing in Azure or in the cluster is changed.
  Mode 'Disabled' or an empty value means AKS does not manage Istio; the
  toolkit's Helm-based Istio scripts can then be used.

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
  get-istio-status, get-aks-addons, enable-istio-injection, install-istiod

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
Initialize-Tk @{ Name = 'get-aks-istio-status'; Purpose = 'Show whether AKS manages Istio on a cluster (the service mesh add-on) and how it is set up.'; Deps = 'az kubectl' } $TkHelp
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

function Invoke-Main {
    Invoke-TkRequire @('resource-group', 'cluster')
    Invoke-TkReport @('AKS-managed Istio status')
    Invoke-TkField @('Cluster', "$($Opt['resource-group'])/$($Opt['cluster'])")
    Invoke-TkShow @('Service mesh add-on mode', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'serviceMeshProfile.mode', '-o', 'tsv')
    Invoke-TkShow @('Installed revisions', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'serviceMeshProfile.istio.revisions', '-o', 'tsv')
    Invoke-TkEvidence @('Managed ingress gateways (mode, enabled)', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'serviceMeshProfile.istio.components.ingressGateways[].[mode,enabled]', '-o', 'tsv')
    Invoke-TkSection @("In the cluster (context $(Get-TkVal 'CTX'))")
    Invoke-TkShow @('Istio as the toolkit sees it', 'fn', 'tk_component_state', 'istio')
    Invoke-TkEvidence @('Control plane (namespace aks-istio-system)', 'ktpl', $Tpl_ready_lines, 'get', 'deployments', '--namespace=aks-istio-system')
    Invoke-TkEvidence @('Ingress gateways (namespace aks-istio-ingress)', 'ktpl', $Tpl_ready_lines, 'get', 'deployments', '--namespace=aks-istio-ingress')
    Invoke-TkSection @('What this means for the toolkit')
    Invoke-TkInfoline @('Mode ''Istio'': AKS owns the control plane. Do NOT install Istio with Helm as well - install-istio-base, install-istiod and install-istio-gateway refuse to run.')
    Invoke-TkInfoline @('Label namespaces with istio.io/rev=asm-X-YY (the revision shown above); the plain istio-injection=enabled label does not work with the add-on.')
    Invoke-TkInfoline @('Set ISTIO_NAMESPACE=aks-istio-system, ISTIO_GATEWAY_NAMESPACE=aks-istio-ingress and ISTIO_GATEWAY_SELECTOR in your aks profile (config/aks.env.example shows the values).')
    Invoke-TkInfoline @('Mesh-wide settings are changed through the ConfigMap istio-shared-configmap-REVISION, not through IstioOperator or Helm values.')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
