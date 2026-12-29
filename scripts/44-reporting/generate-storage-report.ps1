# =============================================================================
# generate-storage-report.ps1 - Write a report of a namespace's storage - claims, volumes, classes and which pods use them.
#
# Category  : 44-reporting (Reports)
# Operation : read-only
# Help      : .\generate-storage-report.ps1 --help   (or generate-storage-report.bat /?)
#
# Generated from registry/44-reporting.yaml by tools/generate.py.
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
  generate-storage-report  (version 1.0.0, category 44-reporting)

PURPOSE
  Write a report of a namespace's storage - claims, volumes, classes and
  which pods use them.

SIMPLE EXPLANATION
  A report is like the end-of-day summary for the manager: the important
  numbers on one page. This script collects information about the reports
  and writes a report you can save or share.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-storage-report.sh [OPTIONS]
  Windows       generate-storage-report.bat [OPTIONS]
  PowerShell    .\generate-storage-report.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./generate-storage-report.sh --namespace database --output-file ./reports/storage-database.md
  Windows
    generate-storage-report.bat --namespace database --output-file .\reports/storage-database.md

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get persistentvolumeclaims -o go-template=<fields>
  kubectl get storageclasses -o go-template=<fields>
  kubectl get pods -o go-template=<fields>
  kubectl get customresourcedefinition volumesnapshots.snapshot.storage.k8s.io -o name

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Save it: --output html --output-file ./reports/NAME.html (the folder must
  exist).
  Used space inside a volume is not visible to the Kubernetes API. With the
  monitoring stack use the query kubelet_volume_stats_used_bytes
  (docs/prometheus/Prometheus-Queries-and-Troubleshooting.md).
  Reclaim policy Delete means: deleting the claim deletes the data.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list persistentvolumeclaims
  get, list storageclasses
  get, list pods
  get, list customresourcedefinition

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
  diagnose-storage, get-persistent-volume-claims, get-storage-classes,
  backup-persistent-data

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
  docs/10-Script-Reference.md
  https://kubernetes.io/docs/reference/kubectl/quick-reference/
  https://prometheus.io/docs/prometheus/latest/querying/basics/
============================================================
'@
Initialize-Tk @{ Name = 'generate-storage-report'; Purpose = 'Write a report of a namespace''s storage - claims, volumes, classes and which pods use them.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_pvc_rows = (@'
{{range .items}}{{.metadata.name}}  {{.status.phase}}  {{.spec.resources.requests.storage}}  class {{with .spec.storageClassName}}{{.}}{{else}}(default){{end}}  {{range .spec.accessModes}}{{.}} {{end}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_pvc_unbound = (@'
{{range .items}}{{if ne .status.phase "Bound"}}{{.metadata.name}}: {{.status.phase}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Storage report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Generated', "$(Get-TkVal 'NOW')")
    Invoke-TkStat @('PersistentVolumeClaims', 'claims', 'count', 'kn', 'get', 'persistentvolumeclaims', '-o', 'name')
    Invoke-TkEvidence @('Claims (name, phase, size, class, access)', 'tpl', $Tpl_pvc_rows, 'persistentvolumeclaims')
    Invoke-TkEvidence @('StorageClasses (name: provisioner, reclaim policy, binding, expandable)', 'ctpl', '{{range .items}}{{.metadata.name}}: {{.provisioner}}, {{.reclaimPolicy}}, {{.volumeBindingMode}}, expand={{or .allowVolumeExpansion false}}{{"\n"}}{{end}}', 'storageclasses')
    Invoke-TkEvidence @('Pods and the claims they mount (pod: claims)', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{$c := ""}}{{range .spec.volumes}}{{with .persistentVolumeClaim}}{{$c = printf "%s%s " $c .claimName}}{{end}}{{end}}{{if $c}}{{$n}}: {{$c}}{{"\n"}}{{end}}{{end}}', 'pods')
    Invoke-TkCheck @('Every claim is Bound', 'empty', '', '15', 'Claims without a volume.', 'diagnose-storage', 'tpl', $Tpl_pvc_unbound, 'persistentvolumeclaims')
    Invoke-TkWcheck @('Volume snapshots are available in this cluster', 'ok', '', '20', 'No VolumeSnapshot CRD: volumes cannot be snapshotted. Use application-level backups (backup-postgresql).', 'backup-persistent-data', 'k', 'get', 'customresourcedefinition', 'volumesnapshots.snapshot.storage.k8s.io', '-o', 'name')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
