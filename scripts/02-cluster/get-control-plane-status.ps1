# =============================================================================
# get-control-plane-status.ps1 - Show what can be seen of the control plane and say clearly when the platform manages it.
#
# Category  : 02-cluster (Cluster Management)
# Operation : read-only
# Help      : .\get-control-plane-status.ps1 --help   (or get-control-plane-status.bat /?)
#
# Generated from registry/02-cluster.yaml by tools/generate.py.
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
  get-control-plane-status  (version 1.0.0, category 02-cluster)

PURPOSE
  Show what can be seen of the control plane and say clearly when the
  platform manages it.

SIMPLE EXPLANATION
  The control plane is like the store manager's office: it decides who works
  where and keeps the official records. This script reads the current
  control plane parts and shows them, so you can see what exists and how it
  is doing.

WHEN TO USE
  - You want to see the current control plane parts.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-control-plane-status.sh [OPTIONS]
  Windows       get-control-plane-status.bat [OPTIONS]
  PowerShell    .\get-control-plane-status.ps1 [OPTIONS]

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
    ./get-control-plane-status.sh
    ./get-control-plane-status.sh --output json
  Windows
    get-control-plane-status.bat
    get-control-plane-status.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get --raw=/readyz
  kubectl get --raw=/readyz/etcd
  kubectl get lease kube-scheduler --namespace=kube-system -o go-template=<fields>
  kubectl get lease kube-controller-manager --namespace=kube-system -o go-template=<fields>
  kubectl get pods --namespace=kube-system --selector=tier=control-plane -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  On AKS, Microsoft runs the API server, etcd, scheduler and controller
  manager. They are not visible as pods; that is reported as managed, not as
  a failure.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get on the non-resource URL /readyz
  get on the non-resource URL /readyz/etcd
  get, list lease
  get, list pods

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  check-api-server, check-scheduler, check-controller-manager,
  check-etcd-status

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
  docs/02-Kubernetes-Basics.md
  https://kubernetes.io/docs/concepts/overview/components/
  https://kubernetes.io/docs/tasks/debug/debug-cluster/
  https://kubernetes.io/docs/reference/using-api/health-checks/
============================================================
'@
Initialize-Tk @{ Name = 'get-control-plane-status'; Purpose = 'Show what can be seen of the control plane and say clearly when the platform manages it.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_lease = (@'
{{.spec.holderIdentity}} (renewed {{.spec.renewTime}})
'@) -replace "`r", ''

$Tpl_cp_pods = (@'
{{range .items}}{{.metadata.name}} {{.status.phase}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Control plane status')
    Invoke-TkField @('Platform', "$(Get-TkVal 'CFG.PLATFORM')")
    Invoke-TkCheck @('API server is ready', 'ok', '', '15', 'The API server reports not ready.', 'check-api-server', 'k', 'get', '--raw=/readyz')
    Invoke-TkWcheck @('etcd answers the API server (/readyz/etcd)', 'ok', '', '15', 'The API server cannot reach etcd. This check is unavailable on some managed platforms.', 'check-etcd-status', 'k', 'get', '--raw=/readyz/etcd')
    Invoke-TkShow @('Scheduler leader (lease)', 'ctpl', $Tpl_lease, 'lease', 'kube-scheduler', '--namespace=kube-system')
    Invoke-TkShow @('Controller manager leader (lease)', 'ctpl', $Tpl_lease, 'lease', 'kube-controller-manager', '--namespace=kube-system')
    $Opt['cp'] = Get-TkValueTry @('ctpl', $Tpl_cp_pods, 'pods', '--namespace=kube-system', '--selector=tier=control-plane')
    if ($Opt['cp']) {
        Invoke-TkEvidence @('Control plane pods in kube-system', 'ctpl', $Tpl_cp_pods, 'pods', '--namespace=kube-system', '--selector=tier=control-plane')
    } else {
        Invoke-TkSkip @('Control plane pods', 'none are visible in kube-system: the platform manages them (normal on AKS and other managed services) or they run outside the cluster')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
