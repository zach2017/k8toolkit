# =============================================================================
# create-scaled-job.ps1 - Create or update a ScaledJob that starts one job per waiting RabbitMQ message.
#
# Category  : 32-keda (KEDA (event-driven autoscaling))
# Operation : CHANGE (modifies resources)
# Help      : .\create-scaled-job.ps1 --help   (or create-scaled-job.bat /?)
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
  create-scaled-job  (version 1.0.0, category 32-keda)

PURPOSE
  Create or update a ScaledJob that starts one job per waiting RabbitMQ
  message.

SIMPLE EXPLANATION
  KEDA is like the supervisor who calls extra cashiers when the queue gets
  long and sends them home when it is quiet - even down to zero. This script
  creates new KEDA components from the options you give it.

WHEN TO USE
  - You need a new KEDA component.

USAGE
  Linux/macOS   ./create-scaled-job.sh --name VALUE --image VALUE --command VALUE --queue-name VALUE --trigger-auth VALUE [OPTIONS]
  Windows       create-scaled-job.bat --name VALUE --image VALUE --command VALUE --queue-name VALUE --trigger-auth VALUE [OPTIONS]
  PowerShell    .\create-scaled-job.ps1 --name VALUE --image VALUE --command VALUE --queue-name VALUE --trigger-auth VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the ScaledJob
  --image VALUE         Container image of the worker (pinned tag or digest)
  --command VALUE       Shell command the worker runs for ONE message
  --queue-name VALUE    RabbitMQ queue to watch
  --trigger-auth VALUE  TriggerAuthentication with the RabbitMQ address

OPTIONAL ARGUMENTS
  --threshold VALUE     Messages per job [default: 1]
  --max-replicas VALUE  Most jobs at the same time [default: 5]
  --polling-interval VALUE
                        Seconds between checks of the queue [default: 15]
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
    ./create-scaled-job.sh --namespace demo --name order-job --image busybox:1.37.0 --command 'echo processing one order; sleep 5' --queue-name orders --trigger-auth rabbitmq-auth --dry-run
  Windows
    create-scaled-job.bat --namespace demo --name order-job --image busybox:1.37.0 --command 'echo processing one order; sleep 5' --queue-name orders --trigger-auth rabbitmq-auth --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <generated manifest: ScaledJob>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The worker runs as a non-root user without a service account token and
  without an Istio sidecar (a sidecar would keep the finished job's pod
  alive).
  Each job must itself take ONE message from the queue and acknowledge it;
  KEDA only starts jobs, it does not hand over messages.
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch scaledjob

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
  get-scaled-jobs, delete-scaled-job, create-trigger-authentication,
  generate-queue-messages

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
Initialize-Tk @{ Name = 'create-scaled-job'; Purpose = 'Create or update a ScaledJob that starts one job per waiting RabbitMQ message.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the ScaledJob'
Add-TkArg 'image' 'value' '' 'image' 1 'Container image of the worker (pinned tag or digest)'
Add-TkArg 'command' 'value' '' 'str' 1 'Shell command the worker runs for ONE message'
Add-TkArg 'queue-name' 'value' '' 'str' 1 'RabbitMQ queue to watch'
Add-TkArg 'trigger-auth' 'value' '' 'k8sname' 1 'TriggerAuthentication with the RabbitMQ address'
Add-TkArg 'threshold' 'value' '1' 'posint' 0 'Messages per job'
Add-TkArg 'max-replicas' 'value' '5' 'posint' 0 'Most jobs at the same time'
Add-TkArg 'polling-interval' 'value' '15' 'posint' 0 'Seconds between checks of the queue'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_scaledjob = (@'
apiVersion: keda.sh/v1alpha1
kind: ScaledJob
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  pollingInterval: %{polling-interval|int}
  maxReplicaCount: %{max-replicas|int}
  successfulJobsHistoryLimit: 3
  failedJobsHistoryLimit: 3
  jobTargetRef:
    backoffLimit: 2
    activeDeadlineSeconds: 600
    template:
      metadata:
        labels:
          app.kubernetes.io/name: %{name}
          sidecar.istio.io/inject: "false"
      spec:
        restartPolicy: Never
        automountServiceAccountToken: false
        securityContext:
          runAsNonRoot: true
          runAsUser: 65534
          seccompProfile:
            type: RuntimeDefault
        containers:
          - name: worker
            image: %{image}
            command: ["sh", "-c", %{command|q}]
            securityContext:
              allowPrivilegeEscalation: false
              capabilities:
                drop: ["ALL"]
            resources:
              requests: {cpu: 20m, memory: 32Mi}
              limits: {memory: 128Mi}
  triggers:
    - type: rabbitmq
      metadata:
        protocol: amqp
        queueName: %{queue-name|q}
        mode: QueueLength
        value: %{threshold|q}
      authenticationRef:
        name: %{trigger-auth}
'@) -replace "`r", ''

function Invoke-Main {
    if (-not (Test-TkOk @('fn', 'tk_image_pinned', "$($Opt['image'])"))) {
        Invoke-TkFail @('8', "The image '$($Opt['image'])' has no fixed tag or digest. Pin it (for example busybox:1.37.0), never 'latest'.")
    }
    Invoke-TkApply @($Tpl_scaledjob)
}

Start-Tk { Invoke-Main }
