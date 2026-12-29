# =============================================================================
# get-aks-node-pool-status.ps1 - Show the state of one node pool in Azure and of its nodes in Kubernetes.
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : read-only
# Help      : .\get-aks-node-pool-status.ps1 --help   (or get-aks-node-pool-status.bat /?)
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
  get-aks-node-pool-status  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Show the state of one node pool in Azure and of its nodes in Kubernetes.

SIMPLE EXPLANATION
  AKS is like renting a fully managed store building from Microsoft: they
  run the manager's office (control plane), you run the departments. This
  script reads the current AKS clusters and shows them, so you can see what
  exists and how it is doing.

WHEN TO USE
  - You want to see the current AKS clusters.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-aks-node-pool-status.sh --node-pool VALUE [OPTIONS]
  Windows       get-aks-node-pool-status.bat --node-pool VALUE [OPTIONS]
  PowerShell    .\get-aks-node-pool-status.ps1 --node-pool VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --node-pool VALUE     Node pool name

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
    ./get-aks-node-pool-status.sh --resource-group rg-demo --cluster aks-demo --node-pool nodepool1
    ./get-aks-node-pool-status.sh --resource-group rg-demo --cluster aks-demo --node-pool nodepool1 --output json
  Windows
    get-aks-node-pool-status.bat --resource-group rg-demo --cluster aks-demo --node-pool nodepool1
    get-aks-node-pool-status.bat --resource-group rg-demo --cluster aks-demo --node-pool nodepool1 --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  az aks nodepool show --resource-group=<resource-group> --cluster-name=<cluster> --name=<node-pool>
  --query provisioningState -o tsv
  az aks nodepool show --resource-group=<resource-group> --cluster-name=<cluster> --name=<node-pool>
  --query powerState.code -o tsv
  az aks nodepool show --resource-group=<resource-group> --cluster-name=<cluster> --name=<node-pool>
  --query vmSize -o tsv
  az aks nodepool show --resource-group=<resource-group> --cluster-name=<cluster> --name=<node-pool>
  --query count -o tsv
  az aks nodepool show --resource-group=<resource-group> --cluster-name=<cluster> --name=<node-pool>
  --query [enableAutoScaling,minCount,maxCount] -o tsv
  az aks nodepool show --resource-group=<resource-group> --cluster-name=<cluster> --name=<node-pool>
  --query orchestratorVersion -o tsv
  az aks nodepool show --resource-group=<resource-group> --cluster-name=<cluster> --name=<node-pool>
  --query nodeImageVersion -o tsv
  az aks nodepool show --resource-group=<resource-group> --cluster-name=<cluster> --name=<node-pool>
  --query nodeTaints -o tsv
  kubectl get nodes --selector=kubernetes.azure.com/agentpool=<node-pool> -o go-template=<fields>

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
  get, list nodes

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): az, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.
  - Authentication failure (exit 10): the Azure CLI is not signed in.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-azure-login; then azure-login if the session expired.

RELATED SCRIPTS
  get-aks-node-pools, get-aks-node-pool-capacity, get-node-status,
  get-not-ready-nodes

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
Initialize-Tk @{ Name = 'get-aks-node-pool-status'; Purpose = 'Show the state of one node pool in Azure and of its nodes in Kubernetes.'; Deps = 'az kubectl' } $TkHelp
Add-TkArg 'resource-group' 'value' '@CFG:AZURE_RESOURCE_GROUP' 'azname' 0 'Azure resource group'
Add-TkArg 'cluster' 'value' '@CFG:AZURE_AKS_CLUSTER' 'azname' 0 'AKS cluster name'
Add-TkArg 'node-pool' 'value' '' 'azname' 1 'Node pool name'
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
    Invoke-TkReport @('AKS node pool status')
    Invoke-TkField @('Node pool', "$($Opt['resource-group'])/$($Opt['cluster'])/$($Opt['node-pool'])")
    Invoke-TkCheck @('Azure reports the pool as Succeeded', 'eq', 'Succeeded', '15', 'The last operation on the node pool failed or is still running.', 'get-aks-activity-logs get-aks-diagnostics', 'az', 'aks', 'nodepool', 'show', "--resource-group=$($Opt['resource-group'])", "--cluster-name=$($Opt['cluster'])", "--name=$($Opt['node-pool'])", '--query', 'provisioningState', '-o', 'tsv')
    Invoke-TkShow @('Power state', 'az', 'aks', 'nodepool', 'show', "--resource-group=$($Opt['resource-group'])", "--cluster-name=$($Opt['cluster'])", "--name=$($Opt['node-pool'])", '--query', 'powerState.code', '-o', 'tsv')
    Invoke-TkShow @('VM size', 'az', 'aks', 'nodepool', 'show', "--resource-group=$($Opt['resource-group'])", "--cluster-name=$($Opt['cluster'])", "--name=$($Opt['node-pool'])", '--query', 'vmSize', '-o', 'tsv')
    Invoke-TkShow @('Node count (Azure)', 'az', 'aks', 'nodepool', 'show', "--resource-group=$($Opt['resource-group'])", "--cluster-name=$($Opt['cluster'])", "--name=$($Opt['node-pool'])", '--query', 'count', '-o', 'tsv')
    Invoke-TkShow @('Autoscaling (enabled, min, max)', 'az', 'aks', 'nodepool', 'show', "--resource-group=$($Opt['resource-group'])", "--cluster-name=$($Opt['cluster'])", "--name=$($Opt['node-pool'])", '--query', '[enableAutoScaling,minCount,maxCount]', '-o', 'tsv')
    Invoke-TkShow @('Kubernetes version', 'az', 'aks', 'nodepool', 'show', "--resource-group=$($Opt['resource-group'])", "--cluster-name=$($Opt['cluster'])", "--name=$($Opt['node-pool'])", '--query', 'orchestratorVersion', '-o', 'tsv')
    Invoke-TkShow @('Node image', 'az', 'aks', 'nodepool', 'show', "--resource-group=$($Opt['resource-group'])", "--cluster-name=$($Opt['cluster'])", "--name=$($Opt['node-pool'])", '--query', 'nodeImageVersion', '-o', 'tsv')
    Invoke-TkEvidence @('Taints', 'az', 'aks', 'nodepool', 'show', "--resource-group=$($Opt['resource-group'])", "--cluster-name=$($Opt['cluster'])", "--name=$($Opt['node-pool'])", '--query', 'nodeTaints', '-o', 'tsv')
    Invoke-TkSection @("Nodes of the pool as Kubernetes sees them (context $(Get-TkVal 'CTX'))")
    Invoke-TkEvidence @('Nodes', 'ctpl', '{{range .items}}{{.metadata.name}}: {{range .status.conditions}}{{if eq .type "Ready"}}Ready={{.status}}{{end}}{{end}} {{.status.nodeInfo.kubeletVersion}}{{"\n"}}{{end}}', 'nodes', "--selector=kubernetes.azure.com/agentpool=$($Opt['node-pool'])")
    Invoke-TkWcheck @('Every node of the pool is Ready', 'empty', '', '15', 'These nodes are not Ready.', 'describe-node get-node-conditions', 'ctpl', '{{range .items}}{{$n := .metadata.name}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}', 'nodes', "--selector=kubernetes.azure.com/agentpool=$($Opt['node-pool'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
