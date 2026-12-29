# =============================================================================
# get-cluster-storage-info.ps1 - Show storage classes, CSI drivers and the state of persistent volumes.
#
# Category  : 02-cluster (Cluster Management)
# Operation : read-only
# Help      : .\get-cluster-storage-info.ps1 --help   (or get-cluster-storage-info.bat /?)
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
  get-cluster-storage-info  (version 1.0.0, category 02-cluster)

PURPOSE
  Show storage classes, CSI drivers and the state of persistent volumes.

SIMPLE EXPLANATION
  Persistent storage is like the stock room: what is put there is still
  there tomorrow, even when the staff changes. This script reads the current
  volumes and shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current volumes.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-cluster-storage-info.sh [OPTIONS]
  Windows       get-cluster-storage-info.bat [OPTIONS]
  PowerShell    .\get-cluster-storage-info.ps1 [OPTIONS]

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
    ./get-cluster-storage-info.sh
    ./get-cluster-storage-info.sh --output json
  Windows
    get-cluster-storage-info.bat
    get-cluster-storage-info.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get storageclasses -o go-template=<fields>
  kubectl get csidrivers -o go-template=<fields>
  kubectl get persistentvolumes -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list storageclasses
  get, list csidrivers
  get, list persistentvolumes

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
  get-storage-classes, get-persistent-volumes, get-unbound-volumes,
  check-storage-capacity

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
Initialize-Tk @{ Name = 'get-cluster-storage-info'; Purpose = 'Show storage classes, CSI drivers and the state of persistent volumes.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_one_per_item = (@'
{{range .items}}x{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_pv_bad = (@'
{{range .items}}{{if and (ne .status.phase "Bound") (ne .status.phase "Available")}}{{.metadata.name}} {{.status.phase}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Cluster storage information')
    Invoke-TkEvidence @('StorageClasses (name, provisioner, default?)', 'ctpl', '{{range .items}}{{.metadata.name}} {{.provisioner}} {{with .metadata.annotations}}{{if eq (index . "storageclass.kubernetes.io/is-default-class") "true"}}(default){{end}}{{end}}{{"\n"}}{{end}}', 'storageclasses')
    Invoke-TkWcheck @('A default StorageClass exists', 'nonempty', '', '15', 'Without a default StorageClass, claims that do not name a class stay Pending.', 'get-storage-classes', 'ctpl', '{{range .items}}{{with .metadata.annotations}}{{if eq (index . "storageclass.kubernetes.io/is-default-class") "true"}}x{{end}}{{end}}{{end}}', 'storageclasses')
    Invoke-TkEvidence @('CSI drivers', 'ctpl', '{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}', 'csidrivers')
    Invoke-TkStat @('PersistentVolumes', 'persistentVolumes', 'count', 'ctpl', $Tpl_one_per_item, 'persistentvolumes')
    Invoke-TkStat @('PersistentVolumeClaims', 'persistentVolumeClaims', 'count', 'ctpl', $Tpl_one_per_item, 'persistentvolumeclaims', '--all-namespaces')
    Invoke-TkWcheck @('No PersistentVolume is Released, Failed or Pending', 'empty', '', '15', 'These volumes are not usable right now.', 'get-persistent-volumes get-unbound-volumes', 'ctpl', $Tpl_pv_bad, 'persistentvolumes')
    Invoke-TkShow @('Volume snapshot support', 'fn', 'tk_snapshot_support')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
