# =============================================================================
# diagnose-pvc.ps1 - Diagnose PersistentVolumeClaims of a namespace that stay unbound or cannot be mounted - claims, storage classes, provisioning events and pods that wait for volumes.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-pvc.ps1 --help   (or diagnose-pvc.bat /?)
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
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
  diagnose-pvc  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose PersistentVolumeClaims of a namespace that stay unbound or cannot
  be mounted - claims, storage classes, provisioning events and pods that
  wait for volumes.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-pvc.sh [OPTIONS]
  Windows       diagnose-pvc.bat [OPTIONS]
  PowerShell    .\diagnose-pvc.ps1 [OPTIONS]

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
    ./diagnose-pvc.sh --namespace database
    ./diagnose-pvc.sh --namespace monitoring --output json
  Windows
    diagnose-pvc.bat --namespace database
    diagnose-pvc.bat --namespace monitoring --output json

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
  kubectl get events --sort-by=.lastTimestamp -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The 'names a StorageClass that exists' line lists the class names that
  unbound claims ask for; compare them with the StorageClass list above it.
  A ReadWriteOnce volume can be attached to ONE node. A second pod on
  another node waits with 'Multi-Attach error' until the first is gone.
  Deleting a claim usually deletes the data (reclaim policy Delete). Never
  'fix' storage by deleting claims.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list persistentvolumeclaims
  get, list storageclasses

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
  get-persistent-volume-claims, get-storage-classes,
  describe-persistent-volume-claim, get-unbound-volumes,
  diagnose-pending-pod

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
  docs/33-Troubleshooting.md
  https://kubernetes.io/docs/tasks/debug/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/
  https://istio.io/latest/docs/ops/common-problems/
  https://keda.sh/docs/latest/troubleshooting/
============================================================
'@
Initialize-Tk @{ Name = 'diagnose-pvc'; Purpose = 'Diagnose PersistentVolumeClaims of a namespace that stay unbound or cannot be mounted - claims, storage classes, provisioning events and pods that wait for volumes.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_pvc_unbound = (@'
{{range .items}}{{if ne .status.phase "Bound"}}{{.metadata.name}}: {{.status.phase}} (class {{with .spec.storageClassName}}{{.}}{{else}}default{{end}}, {{.spec.resources.requests.storage}}){{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_warn_events = (@'
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Storage diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkStat @('PersistentVolumeClaims', 'claims', 'count', 'kn', 'get', 'persistentvolumeclaims', '-o', 'name')
    Invoke-TkCheck @('Every claim is Bound', 'empty', '', '15', 'Pending claims have no volume. WaitForFirstConsumer classes stay Pending until a pod uses the claim - that is normal. Otherwise: no matching StorageClass, no provisioner, or the cloud refused (quota, zone).', 'get-storage-classes describe-persistent-volume-claim', 'tpl', $Tpl_pvc_unbound, 'persistentvolumeclaims')
    Invoke-TkEvidence @('StorageClasses (name: provisioner, binding mode, default)', 'ctpl', '{{range .items}}{{.metadata.name}}: {{.provisioner}}, {{.volumeBindingMode}}{{with .metadata.annotations}}{{if eq (index . "storageclass.kubernetes.io/is-default-class") "true"}}, default{{end}}{{end}}{{"\n"}}{{end}}', 'storageclasses')
    Invoke-TkCheck @('The cluster has a default StorageClass', 'nonempty', '', '8', 'No StorageClass is marked default: claims without storageClassName are never provisioned.', 'get-storage-classes', 'ctpl', '{{range .items}}{{with .metadata.annotations}}{{if eq (index . "storageclass.kubernetes.io/is-default-class") "true"}}x{{"\n"}}{{end}}{{end}}{{end}}', 'storageclasses')
    Invoke-TkCheck @('Every claim names a StorageClass that exists (or none)', 'empty', '', '8', 'Claims that ask for a class the cluster does not have. Classes are named differently per platform: ''standard'' on Kind, ''hostpath'' on Docker Desktop, ''managed-csi'' on AKS.', 'get-storage-classes', 'tpl', '{{range .items}}{{if ne .status.phase "Bound"}}{{with .spec.storageClassName}}{{.}}{{"\n"}}{{end}}{{end}}{{end}}', 'persistentvolumeclaims')
    Invoke-TkWcheck @('No pod waits for a volume', 'empty', '', '20', 'Pods that are scheduled but cannot start because a volume is not attached or mounted.', 'get-pod-events diagnose-pending-pod', 'last', '8', 'grep', '(FailedMount|FailedAttachVolume|FailedScheduling.*PersistentVolumeClaim|ProvisioningFailed)', 'tpl', $Tpl_warn_events, 'events', '--sort-by=.lastTimestamp')
    Invoke-TkWcheck @('No claim is being resized or lost', 'empty', '', '20', 'Claims in an unusual state.', 'describe-persistent-volume-claim', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{if eq .status.phase "Lost"}}{{$n}}: Lost{{"\n"}}{{end}}{{range .status.conditions}}{{$n}}: {{.type}} {{.message}}{{"\n"}}{{end}}{{end}}', 'persistentvolumeclaims')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
