# =============================================================================
# verify-restore.ps1 - Compare a namespace with a backup after a restore - is every object there, and are the workloads ready?
#
# Category  : 40-restore (Restore)
# Operation : read-only
# Help      : .\verify-restore.ps1 --help   (or verify-restore.bat /?)
#
# Generated from registry/40-restore.yaml by tools/generate.py.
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
  verify-restore  (version 1.0.0, category 40-restore)

PURPOSE
  Compare a namespace with a backup after a restore - is every object there,
  and are the workloads ready?

SIMPLE EXPLANATION
  A backup is like a photocopy of the store's records kept in another
  building. This script proves that the backups really work as intended,
  using evidence instead of assumptions.

WHEN TO USE
  - Right after an installation or change.
  - Before you tell someone it works.

USAGE
  Linux/macOS   ./verify-restore.sh --backup-dir VALUE [OPTIONS]
  Windows       verify-restore.bat --backup-dir VALUE [OPTIONS]
  PowerShell    .\verify-restore.ps1 --backup-dir VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --backup-dir VALUE    Backup folder to restore from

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
    ./verify-restore.sh --namespace demo --backup-dir ./backups/namespace-demo-20261228T180000Z
    ./verify-restore.sh --namespace demo-copy --backup-dir ./backups/namespace-demo-20261228T180000Z --output json
  Windows
    verify-restore.bat --namespace demo --backup-dir .\backups/namespace-demo-20261228T180000Z
    verify-restore.bat --namespace demo-copy --backup-dir .\backups/namespace-demo-20261228T180000Z --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployments -o go-template=<fields>
  kubectl get statefulsets -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  'Exists' means an object with the same kind and name is there; its content
  is not compared (kubectl diff -f FILE does that).
  Objects that scale to zero on purpose show as ready with 0 of 0.

REQUIRED DEPENDENCIES
  jq, kubectl
  jq is needed by the Bash version only; PowerShell reads JSON natively.

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list deployments
  get, list statefulsets

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): jq, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  restore-namespace, validate-backup, get-deployment-status,
  get-namespace-errors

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
  docs/31-Backup-and-Restore.md
  https://kubernetes.io/docs/reference/kubectl/generated/kubectl_apply/
  https://kubernetes.io/docs/concepts/storage/volume-snapshots/
============================================================
'@
Initialize-Tk @{ Name = 'verify-restore'; Purpose = 'Compare a namespace with a backup after a restore - is every object there, and are the workloads ready?'; Deps = 'jq kubectl' } $TkHelp
Add-TkArg 'backup-dir' 'value' '' 'path' 1 'Backup folder to restore from'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('Restore verification')
    Invoke-TkField @('Backup folder', "$($Opt['backup-dir'])")
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkCheck @('The backup is complete and unchanged', 'empty', '', '8', 'The backup failed its integrity check.', 'validate-backup', 'fn', 'tk_backup_validate', "$($Opt['backup-dir'])")
    Invoke-TkEvidence @('Backup', 'fn', 'tk_backup_summary', "$($Opt['backup-dir'])")
    Invoke-TkCheck @('Every object of the backup exists in the namespace', 'empty', '', '6', 'These objects of the backup are missing from the namespace.', 'restore-namespace', 'fn', 'tk_restore_missing', "$($Opt['backup-dir'])", "$(Get-TkVal 'NS')")
    Invoke-TkCheck @('Every Deployment in the namespace is ready', 'empty', '', '15', 'Deployments that are not ready. After a restore the usual reasons are missing Secrets, missing data or missing images.', 'get-deployment-errors get-pods describe-pod', 'tpl', '{{range .items}}{{if ne (or .status.readyReplicas 0) (or .spec.replicas 0)}}{{.metadata.name}} {{or .status.readyReplicas 0}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}', 'deployments')
    Invoke-TkWcheck @('Every StatefulSet in the namespace is ready', 'empty', '', '15', 'StatefulSets that are not ready.', 'get-pods describe-pod', 'tpl', '{{range .items}}{{if ne (or .status.readyReplicas 0) (or .spec.replicas 0)}}{{.metadata.name}} {{or .status.readyReplicas 0}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}', 'statefulsets')
    Invoke-TkEvidence @('Secrets the backup knew (name, type, keys) - check that they exist again', 'fn', 'tk_file_text', "$($Opt['backup-dir'])/secrets/secrets-inventory.tsv")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
