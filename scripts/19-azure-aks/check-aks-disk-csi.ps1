# =============================================================================
# check-aks-disk-csi.ps1 - Check that the Azure Disk CSI driver is enabled and running.
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : read-only
# Help      : .\check-aks-disk-csi.ps1 --help   (or check-aks-disk-csi.bat /?)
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
  check-aks-disk-csi  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Check that the Azure Disk CSI driver is enabled and running.

SIMPLE EXPLANATION
  Persistent storage is like the stock room: what is put there is still
  there tomorrow, even when the staff changes. This script inspects the
  volumes and tells you PASS or FAIL for each thing it looked at. It only
  looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-aks-disk-csi.sh [OPTIONS]
  Windows       check-aks-disk-csi.bat [OPTIONS]
  PowerShell    .\check-aks-disk-csi.ps1 [OPTIONS]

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
    ./check-aks-disk-csi.sh --resource-group rg-demo --cluster aks-demo
    ./check-aks-disk-csi.sh --resource-group rg-demo --cluster aks-demo --output json
  Windows
    check-aks-disk-csi.bat --resource-group rg-demo --cluster aks-demo
    check-aks-disk-csi.bat --resource-group rg-demo --cluster aks-demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  storageProfile.diskCsiDriver.enabled -o tsv
  kubectl get csidriver disk.csi.azure.com -o name
  kubectl get daemonsets --namespace=kube-system --selector=app=csi-azuredisk-node -o
  go-template=<fields>
  kubectl get storageclasses -o go-template=<fields>
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  storageProfile.snapshotController.enabled -o tsv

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
  get, list csidriver
  get, list storageclasses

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
  get-aks-storage-classes, check-aks-file-csi, diagnose-storage,
  get-volume-snapshots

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
Initialize-Tk @{ Name = 'check-aks-disk-csi'; Purpose = 'Check that the Azure Disk CSI driver is enabled and running.'; Deps = 'az kubectl' } $TkHelp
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

$Tpl_sc_disk = (@'
{{range .items}}{{if eq .provisioner "disk.csi.azure.com"}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkRequire @('resource-group', 'cluster')
    Invoke-TkReport @('Azure Disk CSI check')
    Invoke-TkField @('Cluster', "$($Opt['resource-group'])/$($Opt['cluster'])")
    Invoke-TkWcheck @('The driver is enabled in the cluster profile', 'eq', 'true', '8', 'AKS reports the Azure Disk CSI driver as disabled.', 'get-aks-addons', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'storageProfile.diskCsiDriver.enabled', '-o', 'tsv')
    Invoke-TkCheck @('The CSIDriver object exists', 'ok', '', '6', 'Kubernetes has no driver named disk.csi.azure.com, so disk claims cannot be provisioned.', 'get-storage-classes', 'k', 'get', 'csidriver', 'disk.csi.azure.com', '-o', 'name')
    Invoke-TkEvidence @('Driver pods on the nodes (kube-system)', 'ktpl', $Tpl_ready_lines, 'get', 'daemonsets', '--namespace=kube-system', '--selector=app=csi-azuredisk-node')
    Invoke-TkCheck @('A storage class uses the driver', 'nonempty', '', '6', 'No StorageClass points at disk.csi.azure.com.', 'get-aks-storage-classes', 'ctpl', $Tpl_sc_disk, 'storageclasses')
    Invoke-TkShow @('Snapshot controller enabled', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'storageProfile.snapshotController.enabled', '-o', 'tsv')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
