# =============================================================================
# backup-istio-configuration.ps1 - Back up the Istio configuration of a namespace (gateways, routes, destination rules, security policies, telemetry).
#
# Category  : 39-backup (Backup)
# Operation : read-only
# Help      : .\backup-istio-configuration.ps1 --help   (or backup-istio-configuration.bat /?)
#
# Generated from registry/39-backup.yaml by tools/generate.py.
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
  backup-istio-configuration  (version 1.0.0, category 39-backup)

PURPOSE
  Back up the Istio configuration of a namespace (gateways, routes,
  destination rules, security policies, telemetry).

SIMPLE EXPLANATION
  A backup is like a photocopy of the store's records kept in another
  building. This script saves a copy of the backups to files on this
  computer. It reads from the cluster and does not change it.

WHEN TO USE
  - Before a risky change.
  - On a schedule.

USAGE
  Linux/macOS   ./backup-istio-configuration.sh [OPTIONS]
  Windows       backup-istio-configuration.bat [OPTIONS]
  PowerShell    .\backup-istio-configuration.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --output-dir VALUE    Folder in which the backup folder is created
                        [default: ./backups]
  --selector VALUE      Only objects with these labels, for example
                        app.kubernetes.io/name=shop
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./backup-istio-configuration.sh --namespace demo
  Windows
    backup-istio-configuration.bat --namespace demo

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Mesh-wide objects live in the Istio root namespace (istio-system): back
  that namespace up as well. Gateway objects live in the gateway's namespace
  (istio-ingress).
  Cluster-generated fields (uid, resourceVersion, status, the namespace,
  cluster IP addresses ...) are removed, so the files can be applied
  elsewhere. Objects owned by a controller, such as the HPA that KEDA
  creates, are left out.
  A backup never overwrites an older one: each run makes a new folder with a
  time stamp.
  Needs jq on this computer (Linux, macOS and Windows alike); openssl as
  well for --include-secrets.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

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
  restore-istio-configuration, backup-namespace, validate-backup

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
  https://kubernetes.io/docs/concepts/cluster-administration/manage-deployment/
  https://kubernetes.io/docs/concepts/storage/volume-snapshots/
  https://helm.sh/docs/helm/helm_get_values/
============================================================
'@
Initialize-Tk @{ Name = 'backup-istio-configuration'; Purpose = 'Back up the Istio configuration of a namespace (gateways, routes, destination rules, security policies, telemetry).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'output-dir' 'value' './backups' 'path' 0 'Folder in which the backup folder is created'
Add-TkArg 'selector' 'value' '' 'str' 0 'Only objects with these labels, for example app.kubernetes.io/name=shop'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkBackupRun @("$($Opt['output-dir'])/istio-configuration-$(Get-TkVal 'NS')-$(Get-TkVal 'STAMP')", "istio-configuration of $(Get-TkVal 'NS')", 'istio', "$($Opt['selector'])", '', 'none')
}

Start-Tk { Invoke-Main }
