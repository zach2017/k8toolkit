# =============================================================================
# get-keyvault-csi-provider-status.ps1 - Show the state of the Azure Key Vault provider for the Secrets Store CSI driver - Helm release, pods, images and Services.
#
# Category  : 48-optional-components (Optional components)
# Operation : read-only
# Help      : .\get-keyvault-csi-provider-status.ps1 --help   (or get-keyvault-csi-provider-status.bat /?)
#
# Generated from registry/48-optional-components.yaml by tools/generate.py.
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
  get-keyvault-csi-provider-status  (version 1.0.0, category 48-optional-components)

PURPOSE
  Show the state of the Azure Key Vault provider for the Secrets Store CSI
  driver - Helm release, pods, images and Services.

SIMPLE EXPLANATION
  Optional components are like extra counters a store may add (a coffee bar,
  a pharmacy): useful, but the store runs without them. This script reads
  the current optional components and shows them, so you can see what exists
  and how it is doing.

WHEN TO USE
  - You want to see the current optional components.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-keyvault-csi-provider-status.sh [OPTIONS]
  Windows       get-keyvault-csi-provider-status.bat [OPTIONS]
  PowerShell    .\get-keyvault-csi-provider-status.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --fail-on-warning     Return exit code 20 when warnings are found
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./get-keyvault-csi-provider-status.sh
    ./get-keyvault-csi-provider-status.sh --output json
  Windows
    get-keyvault-csi-provider-status.bat
    get-keyvault-csi-provider-status.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  helm list --namespace=<namespace> --filter=^<release>$ --no-headers
  kubectl get pods --namespace=<namespace>
  --selector=app.kubernetes.io/instance=csi-secrets-store-provider-azure -o name
  kubectl get pods --namespace=<namespace>
  --selector=app.kubernetes.io/instance=csi-secrets-store-provider-azure -o go-template=<fields>
  kubectl get services --namespace=<namespace> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  It mounts secrets, keys and certificates from Azure Key Vault into pods as
  files.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get, list pods
  get, list services

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.

RELATED SCRIPTS
  verify-keyvault-csi-provider, get-keyvault-csi-provider-errors,
  get-keyvault-csi-provider-logs, install-keyvault-csi-provider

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
  docs/36-Production-Readiness.md
  https://www.rabbitmq.com/docs
  https://external-secrets.io/latest/
  https://strimzi.io/documentation/
  https://argo-cd.readthedocs.io/en/stable/
============================================================
'@
Initialize-Tk @{ Name = 'get-keyvault-csi-provider-status'; Purpose = 'Show the state of the Azure Key Vault provider for the Secrets Store CSI driver - Helm release, pods, images and Services.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_not_ready_pods = (@'
{{range .items}}{{$n := .metadata.name}}{{if eq .status.phase "Running"}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}} is Running but not Ready{{"\n"}}{{end}}{{end}}{{else if ne .status.phase "Succeeded"}}{{$n}} is {{.status.phase}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_pod_rows = (@'
{{range .items}}{{.metadata.name}}  {{.status.phase}}  restarts {{range .status.containerStatuses}}{{.restartCount}} {{end}} {{range .spec.containers}}{{.image}} {{end}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkLreport @('Status of keyvault-csi-provider')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'VER.keyvault_csi.namespace')")
    Invoke-TkField @('Pinned chart', "$(Get-TkVal 'VER.keyvault_csi.chart') $(Get-TkVal 'VER.keyvault_csi.chart_version')")
    Invoke-TkShow @('Helm release', 'h', 'list', "--namespace=$(Get-TkVal 'VER.keyvault_csi.namespace')", "--filter=^$(Get-TkVal 'VER.keyvault_csi.release')`$", '--no-headers')
    Invoke-TkCheck @('Pods of the component exist', 'nonempty', '', '6', 'No pod carries the label app.kubernetes.io/instance=csi-secrets-store-provider-azure in the namespace: the component is not installed (or labels its pods differently - look at get-pods).', 'install-keyvault-csi-provider get-pods', 'k', 'get', 'pods', "--namespace=$(Get-TkVal 'VER.keyvault_csi.namespace')", '--selector=app.kubernetes.io/instance=csi-secrets-store-provider-azure', '-o', 'name')
    Invoke-TkCheck @('Every pod is ready', 'empty', '', '15', 'Pods of the component that are not ready.', 'get-keyvault-csi-provider-errors describe-pod', 'ctpl', $Tpl_not_ready_pods, 'pods', "--namespace=$(Get-TkVal 'VER.keyvault_csi.namespace')", '--selector=app.kubernetes.io/instance=csi-secrets-store-provider-azure')
    Invoke-TkEvidence @('Pods (name, phase, restarts, images)', 'ctpl', $Tpl_pod_rows, 'pods', "--namespace=$(Get-TkVal 'VER.keyvault_csi.namespace')", '--selector=app.kubernetes.io/instance=csi-secrets-store-provider-azure')
    Invoke-TkEvidence @('Services in the namespace (name, type, ports)', 'ctpl', '{{range .items}}{{.metadata.name}}  {{.spec.type}}  {{range .spec.ports}}{{.port}} {{end}}{{"\n"}}{{end}}', 'services', "--namespace=$(Get-TkVal 'VER.keyvault_csi.namespace')")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
