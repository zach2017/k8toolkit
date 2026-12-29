# =============================================================================
# uninstall-kafka.ps1 - Delete the demonstration Kafka cluster (its volume claim, and with it the data, is kept unless you delete it).
#
# Category  : 48-optional-components (Optional components)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\uninstall-kafka.ps1 --help   (or uninstall-kafka.bat /?)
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
  uninstall-kafka  (version 1.0.0, category 48-optional-components)

PURPOSE
  Delete the demonstration Kafka cluster (its volume claim, and with it the
  data, is kept unless you delete it).

SIMPLE EXPLANATION
  Optional components are like extra counters a store may add (a coffee bar,
  a pharmacy): useful, but the store runs without them. This script removes
  the optional components from the cluster after asking for confirmation.

WHEN TO USE
  - The component is no longer needed.
  - You are cleaning up a demonstration.

USAGE
  Linux/macOS   ./uninstall-kafka.sh [OPTIONS]
  Windows       uninstall-kafka.bat [OPTIONS]
  PowerShell    .\uninstall-kafka.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Name of the Kafka cluster [default: demo-kafka]
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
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
    ./uninstall-kafka.sh --dry-run
    ./uninstall-kafka.sh --yes
  Windows
    uninstall-kafka.bat --dry-run
    uninstall-kafka.bat --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get crd kafkas.kafka.strimzi.io -o name
  kubectl delete kafkanodepools.kafka.strimzi.io --selector=strimzi.io/cluster=<name>
  --namespace=<kns> --ignore-not-found (adds --dry-run=server with --dry-run)
  kubectl delete kafkas.kafka.strimzi.io <name> --namespace=<kns> --ignore-not-found (adds
  --dry-run=server with --dry-run)

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: likely.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list crd
  delete kafkanodepools
  delete kafkas

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - User cancellation (exit 18): the confirmation was answered with "no".

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  install-kafka, get-kafka-status, uninstall-strimzi,
  delete-persistent-volume-claim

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
Initialize-Tk @{ Name = 'uninstall-kafka'; Purpose = 'Delete the demonstration Kafka cluster (its volume claim, and with it the data, is kept unless you delete it).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' 'demo-kafka' 'k8sname' 0 'Name of the Kafka cluster'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['kns'] = "$(Get-TkVal 'VER.kafka.namespace')"
    if (-not (Test-TkOk @('k', 'get', 'crd', 'kafkas.kafka.strimzi.io', '-o', 'name'))) {
        Invoke-TkNote @('The Kafka resource type of Strimzi is not installed in this cluster, so there is no Kafka cluster to delete. Nothing was changed.')
    } else {
        Invoke-TkConfirm @("Delete Kafka cluster '$($Opt['name'])' and its node pools in namespace '$($Opt['kns'])'?")
        Invoke-TkCmutate @("Delete the node pools of Kafka cluster $($Opt['name']) in namespace $($Opt['kns'])", 'delete', 'kafkanodepools.kafka.strimzi.io', "--selector=strimzi.io/cluster=$($Opt['name'])", "--namespace=$($Opt['kns'])", '--ignore-not-found')
        Invoke-TkCmutate @("Delete Kafka cluster $($Opt['name']) in namespace $($Opt['kns'])", 'delete', 'kafkas.kafka.strimzi.io', "$($Opt['name'])", "--namespace=$($Opt['kns'])", '--ignore-not-found')
        if (-not $Opt['dry-run']) {
            Invoke-TkNote @("PersistentVolumeClaims are kept: kubectl get persistentvolumeclaims --namespace $($Opt['kns']). Deleting them deletes the data for good (delete-persistent-volume-claim).")
        }
    }
}

Start-Tk { Invoke-Main }
