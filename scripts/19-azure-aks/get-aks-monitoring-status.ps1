# =============================================================================
# get-aks-monitoring-status.ps1 - Show whether managed Prometheus, Container insights and managed Grafana are connected to an AKS cluster.
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : read-only
# Help      : .\get-aks-monitoring-status.ps1 --help   (or get-aks-monitoring-status.bat /?)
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
  get-aks-monitoring-status  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Show whether managed Prometheus, Container insights and managed Grafana
  are connected to an AKS cluster.

SIMPLE EXPLANATION
  AKS is like renting a fully managed store building from Microsoft: they
  run the manager's office (control plane), you run the departments. This
  script reads the current AKS clusters and shows them, so you can see what
  exists and how it is doing.

WHEN TO USE
  - You want to see the current AKS clusters.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-aks-monitoring-status.sh [OPTIONS]
  Windows       get-aks-monitoring-status.bat [OPTIONS]
  PowerShell    .\get-aks-monitoring-status.ps1 [OPTIONS]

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
    ./get-aks-monitoring-status.sh --resource-group rg-demo --cluster aks-demo
    ./get-aks-monitoring-status.sh --resource-group rg-demo --cluster aks-demo --output json
  Windows
    get-aks-monitoring-status.bat --resource-group rg-demo --cluster aks-demo
    get-aks-monitoring-status.bat --resource-group rg-demo --cluster aks-demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  azureMonitorProfile.metrics.enabled -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  addonProfiles.omsagent.enabled -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  addonProfiles.omsagent.config.logAnalyticsWorkspaceResourceID -o tsv
  kubectl get daemonsets,deployments --namespace=kube-system --selector=rsName=ama-metrics -o
  go-template=<fields>
  kubectl get daemonsets,deployments --namespace=kube-system --selector=component=ama-logs-agent -o
  go-template=<fields>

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
  get-prometheus-status, get-aks-addons, install-prometheus,
  create-scaled-object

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
Initialize-Tk @{ Name = 'get-aks-monitoring-status'; Purpose = 'Show whether managed Prometheus, Container insights and managed Grafana are connected to an AKS cluster.'; Deps = 'az kubectl' } $TkHelp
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
    Invoke-TkReport @('AKS monitoring status')
    Invoke-TkField @('Cluster', "$($Opt['resource-group'])/$($Opt['cluster'])")
    Invoke-TkShow @('Managed Prometheus (Azure Monitor metrics add-on)', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'azureMonitorProfile.metrics.enabled', '-o', 'tsv')
    Invoke-TkShow @('Container insights (logs add-on)', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'addonProfiles.omsagent.enabled', '-o', 'tsv')
    Invoke-TkShow @('Log Analytics workspace', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'addonProfiles.omsagent.config.logAnalyticsWorkspaceResourceID', '-o', 'tsv')
    Invoke-TkSection @("In the cluster (context $(Get-TkVal 'CTX'))")
    Invoke-TkEvidence @('Azure Monitor agents (kube-system)', 'ktpl', $Tpl_ready_lines, 'get', 'daemonsets,deployments', '--namespace=kube-system', '--selector=rsName=ama-metrics')
    Invoke-TkEvidence @('Container insights agents (kube-system)', 'ktpl', $Tpl_ready_lines, 'get', 'daemonsets,deployments', '--namespace=kube-system', '--selector=component=ama-logs-agent')
    Invoke-TkShow @('In-cluster Prometheus installed by this toolkit', 'fn', 'tk_component_state', 'monitoring')
    Invoke-TkSection @('Choosing')
    Invoke-TkInfoline @('Managed Prometheus and managed Grafana are Azure services billed by use; the in-cluster kube-prometheus-stack runs on your nodes. Use one of them for the demo dashboards, not both, unless you know why.')
    Invoke-TkInfoline @('KEDA''s Prometheus scaler needs a query address. For managed Prometheus that is the Azure Monitor workspace query endpoint with workload identity; for the in-cluster stack it is the Prometheus Service (get-prometheus-status).')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
