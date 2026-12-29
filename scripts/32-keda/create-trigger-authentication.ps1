# =============================================================================
# create-trigger-authentication.ps1 - Create or update a TriggerAuthentication - where a trigger finds its credentials (a Secret or a workload identity).
#
# Category  : 32-keda (KEDA (event-driven autoscaling))
# Operation : CHANGE (modifies resources)
# Help      : .\create-trigger-authentication.ps1 --help   (or create-trigger-authentication.bat /?)
#
# Generated from registry/32-keda.yaml by tools/generate.py.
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
  create-trigger-authentication  (version 1.0.0, category 32-keda)

PURPOSE
  Create or update a TriggerAuthentication - where a trigger finds its
  credentials (a Secret or a workload identity).

SIMPLE EXPLANATION
  A TriggerAuthentication is a note that says 'the key for the queue is in
  drawer X'. The ScaledObject carries no password itself; KEDA fetches it
  from the Secret, or signs in with the pod's cloud identity.

WHEN TO USE
  - You need a new KEDA component.

USAGE
  Linux/macOS   ./create-trigger-authentication.sh --name VALUE [OPTIONS]
  Windows       create-trigger-authentication.bat --name VALUE [OPTIONS]
  PowerShell    .\create-trigger-authentication.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the TriggerAuthentication

OPTIONAL ARGUMENTS
  --secret VALUE        Kubernetes Secret that holds the credentials
  --parameter VALUE     Trigger parameter and Secret key as PARAMETER=KEY,
                        for example host=host (repeatable)
  --pod-identity VALUE  Use the pod's cloud identity instead of a Secret
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./create-trigger-authentication.sh --namespace demo --name rabbitmq-auth --secret rabbitmq-connection --parameter host=host --dry-run
    ./create-trigger-authentication.sh --namespace demo --name servicebus-auth --pod-identity azure-workload
  Windows
    create-trigger-authentication.bat --namespace demo --name rabbitmq-auth --secret rabbitmq-connection --parameter host=host --dry-run
    create-trigger-authentication.bat --namespace demo --name servicebus-auth --pod-identity azure-workload

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get secret <secret> -o name
  kubectl apply -f <generated manifest: TriggerAuthentication>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The values stay in the Kubernetes Secret; this object only points to them.
  rabbitmq needs the parameter 'host' =
  amqp://USER:PASSWORD@HOST:5672/VHOST; install-rabbitmq creates the Secret
  rabbitmq-connection with that key.
  On AKS prefer --pod-identity azure-workload (workload identity): no secret
  to store or rotate.
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list secret
  get, create, patch triggerauthentication

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  get-trigger-authentication, create-scaled-object, create-scaled-job,
  install-rabbitmq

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
  docs/26-KEDA-Autoscaling.md
  https://keda.sh/docs/latest/concepts/scaling-deployments/
  https://keda.sh/docs/latest/reference/scaledobject-spec/
  https://keda.sh/docs/latest/scalers/
  https://learn.microsoft.com/azure/aks/keda-about
============================================================
'@
Initialize-Tk @{ Name = 'create-trigger-authentication'; Purpose = 'Create or update a TriggerAuthentication - where a trigger finds its credentials (a Secret or a workload identity).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the TriggerAuthentication'
Add-TkArg 'secret' 'value' '' 'k8sname' 0 'Kubernetes Secret that holds the credentials'
Add-TkArg 'parameter' 'multi' '' 'kv' 0 'Trigger parameter and Secret key as PARAMETER=KEY, for example host=host (repeatable)'
Add-TkArg 'pod-identity' 'value' '' 'enum:azure-workload,aws,gcp' 0 'Use the pod''s cloud identity instead of a Secret'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_triggerauth = (@'
apiVersion: keda.sh/v1alpha1
kind: TriggerAuthentication
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  podIdentity: #?pod-identity
    provider: %{pod-identity} #?pod-identity
  secretTargetRef: #?parameter
    - {parameter: %{k}, name: %{secret}, key: %{v}} #*parameter
'@) -replace "`r", ''

function Invoke-Main {
    if ((-not $Opt['pod-identity']) -and (-not $Opt['parameter'])) {
        Invoke-TkFail @('2', 'Give --secret with --parameter PARAMETER=KEY, or --pod-identity.')
    }
    if ($Opt['parameter']) {
        Invoke-TkRequire @('secret')
        if (-not (Test-TkOk @('kn', 'get', 'secret', "$($Opt['secret'])", '-o', 'name'))) {
            Invoke-TkWarn @("Secret $($Opt['secret']) does not exist in namespace $(Get-TkVal 'NS') yet: the trigger will fail until it does.")
        }
    }
    Invoke-TkApply @($Tpl_triggerauth)
}

Start-Tk { Invoke-Main }
