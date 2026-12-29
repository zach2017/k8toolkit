# =============================================================================
# install-kafka.ps1 - Create a single-node Kafka cluster with the Strimzi operator (the official Strimzi example, sized for a demonstration).
#
# Category  : 48-optional-components (Optional components)
# Operation : CHANGE (modifies resources)
# Help      : .\install-kafka.ps1 --help   (or install-kafka.bat /?)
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
  install-kafka  (version 1.0.0, category 48-optional-components)

PURPOSE
  Create a single-node Kafka cluster with the Strimzi operator (the official
  Strimzi example, sized for a demonstration).

SIMPLE EXPLANATION
  Optional components are like extra counters a store may add (a coffee bar,
  a pharmacy): useful, but the store runs without them. This script installs
  the pinned version of the optional components with Helm and waits until it
  is ready.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-kafka.sh [OPTIONS]
  Windows       install-kafka.bat [OPTIONS]
  PowerShell    .\install-kafka.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --manifest VALUE      Kafka manifest to apply (default:
                        manifests/optional/kafka/kafka-single-node.yaml)
  --dry-run             Preview the change without applying it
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
    ./install-kafka.sh --dry-run
    ./install-kafka.sh
  Windows
    install-kafka.bat --dry-run
    install-kafka.bat

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get customresourcedefinition kafkas.kafka.strimzi.io -o name
  kubectl create namespace <kns> --dry-run=client -o yaml | kubectl apply -f -
  kubectl apply --namespace=<kns> --filename=<manifest> (adds --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  A demonstration set-up: one replica, no redundancy. Do not put data you
  need into it.
  The manifest is Strimzi's own single-node example (API
  kafka.strimzi.io/v1, Kafka 4.4.0) with other names and a 5 GiB volume.
  The operator must watch the namespace: install-strimzi installs it into
  the same namespace (kafka).
  The volume survives uninstall-kafka unless you delete its
  PersistentVolumeClaim.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list customresourcedefinition
  get, create, patch namespace
  get, create, patch on the applied resources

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  install-strimzi, get-kafka-status, uninstall-kafka, create-scaled-object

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
Initialize-Tk @{ Name = 'install-kafka'; Purpose = 'Create a single-node Kafka cluster with the Strimzi operator (the official Strimzi example, sized for a demonstration).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'manifest' 'value' '' 'file' 0 'Kafka manifest to apply (default: manifests/optional/kafka/kafka-single-node.yaml)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not (Test-TkOk @('k', 'get', 'customresourcedefinition', 'kafkas.kafka.strimzi.io', '-o', 'name'))) {
        Invoke-TkFail @('6', 'The Strimzi operator is not installed (no Kafka CRD). Run install-strimzi first.')
    }
    if (-not $Opt['manifest']) { $Opt['manifest'] = "$(Get-TkVal 'ROOT')/manifests/optional/kafka/kafka-single-node.yaml" }
    $Opt['kns'] = "$(Get-TkVal 'VER.kafka.namespace')"
    Invoke-TkCensure @("Namespace $($Opt['kns'])", 'namespace', "$($Opt['kns'])")
    Invoke-TkCmutate @("Apply the Kafka cluster from $($Opt['manifest']) in namespace $($Opt['kns'])", 'apply', "--namespace=$($Opt['kns'])", "--filename=$($Opt['manifest'])")
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Strimzi now creates the cluster (two to five minutes). Watch: get-kafka-status')
        Invoke-TkNote @("Inside the cluster: demo-kafka-kafka-bootstrap.$($Opt['kns']).svc:9092")
    }
}

Start-Tk { Invoke-Main }
