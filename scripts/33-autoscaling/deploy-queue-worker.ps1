# =============================================================================
# deploy-queue-worker.ps1 - Deploy the demonstration worker - a tiny Deployment that takes messages from a RabbitMQ queue one by one, so a queue-driven autoscaler has something to scale.
#
# Category  : 33-autoscaling (Autoscaling and load tests)
# Operation : CHANGE (modifies resources)
# Help      : .\deploy-queue-worker.ps1 --help   (or deploy-queue-worker.bat /?)
#
# Generated from registry/33-autoscaling.yaml by tools/generate.py.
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
  deploy-queue-worker  (version 1.0.0, category 33-autoscaling)

PURPOSE
  Deploy the demonstration worker - a tiny Deployment that takes messages
  from a RabbitMQ queue one by one, so a queue-driven autoscaler has
  something to scale.

SIMPLE EXPLANATION
  The worker is one cashier at the order counter. It takes one ticket from
  the queue, spends a moment on it, and takes the next. When many tickets
  wait, the shift manager (KEDA) opens more counters - more copies of this
  pod. When no ticket waits, all counters close.

WHEN TO USE
  - You want to watch KEDA scale a workload from zero when messages arrive,
    and back to zero when the queue is empty.
  - You need a harmless consumer for the RabbitMQ demonstration.

USAGE
  Linux/macOS   ./deploy-queue-worker.sh [OPTIONS]
  Windows       deploy-queue-worker.bat [OPTIONS]
  PowerShell    .\deploy-queue-worker.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Name of the worker Deployment [default:
                        queue-worker]
  --queue VALUE         Queue the worker empties (letters, digits, dot,
                        underscore, hyphen) [default: orders]
  --work-seconds VALUE  Seconds the worker spends on one message (1 to 60; a
                        slower worker lets the queue grow) [default: 2]
  --image VALUE         Image with curl and a shell (default: the pinned
                        curl image)
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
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
    ./deploy-queue-worker.sh --namespace demo --dry-run
    ./deploy-queue-worker.sh --namespace demo
    ./deploy-queue-worker.sh --namespace demo --queue orders --work-seconds 5
  Windows
    deploy-queue-worker.bat --namespace demo --dry-run
    deploy-queue-worker.bat --namespace demo
    deploy-queue-worker.bat --namespace demo --queue orders --work-seconds 5

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get secret rabbitmq-connection -o name
  kubectl apply -f <generated manifest: Deployment>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The manifest sets no replica count on purpose: Kubernetes starts one pod,
  and from then on KEDA (create-scaled-object) decides. Running this script
  again does not fight the autoscaler.
  The worker signs in with the file curl-config from the Secret
  rabbitmq-connection, mounted read-only. The password is in no environment
  variable and on no command line.
  It runs as a non-root user, with a read-only file system, without
  capabilities and without a service account token.
  Messages are taken through RabbitMQ's management interface and are gone
  afterwards. That is fine for a demonstration and too slow for real work: a
  real consumer uses AMQP.
  If the namespace has a NetworkPolicy that blocks outgoing traffic, allow
  it to the messaging namespace (create-network-policy --type
  allow-egress-to-namespace).
  Remove it with delete-deployment --name queue-worker, or with the cleanup
  scripts (the Deployment carries the toolkit label).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list secret
  get, create, patch deployment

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
  install-rabbitmq, create-scaled-object, generate-queue-messages,
  verify-scale-up, verify-scale-to-zero, run-keda-demo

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
  https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/
  https://kubernetes.io/docs/tasks/debug/debug-cluster/resource-metrics-pipeline/
  https://keda.sh/docs/latest/concepts/scaling-deployments/
============================================================
'@
Initialize-Tk @{ Name = 'deploy-queue-worker'; Purpose = 'Deploy the demonstration worker - a tiny Deployment that takes messages from a RabbitMQ queue one by one, so a queue-driven autoscaler has something to scale.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' 'queue-worker' 'k8sname' 0 'Name of the worker Deployment'
Add-TkArg 'queue' 'value' 'orders' 'name' 0 'Queue the worker empties (letters, digits, dot, underscore, hyphen)'
Add-TkArg 'work-seconds' 'value' '2' 'posint' 0 'Seconds the worker spends on one message (1 to 60; a slower worker lets the queue grow)'
Add-TkArg 'image' 'value' '' 'image' 0 'Image with curl and a shell (default: the pinned curl image)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_queue_worker = (@'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/name: %{name}
    app.kubernetes.io/component: queue-worker
    app.kubernetes.io/part-of: k8s-platform-toolkit
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  selector:
    matchLabels:
      app.kubernetes.io/name: %{name}
  template:
    metadata:
      labels:
        app.kubernetes.io/name: %{name}
        app.kubernetes.io/component: queue-worker
        app.kubernetes.io/part-of: k8s-platform-toolkit
    spec:
      automountServiceAccountToken: false
      terminationGracePeriodSeconds: 5
      securityContext:
        runAsNonRoot: true
        runAsUser: 100
        runAsGroup: 101
        seccompProfile:
          type: RuntimeDefault
      containers:
        - name: worker
          image: %{image}
          imagePullPolicy: IfNotPresent
          command: ["/bin/sh", "-c"]
          args:
            - |
              api="$RABBITMQ_API/api/queues/%2F/$QUEUE"
              call() { curl --silent --show-error --fail --max-time 20 --config /run/rabbitmq/curl-config --header 'content-type: application/json' "$@"; }
              echo "worker started for queue $QUEUE"
              until call --request PUT --data '{"auto_delete":false,"durable":true,"arguments":{}}' --output /dev/null "$api"; do
                echo "RabbitMQ is not ready yet; trying again in 5 seconds"; sleep 5
              done
              while true; do
                if body="$(call --request POST --data '{"count":1,"ackmode":"ack_requeue_false","encoding":"auto"}' "$api/get")"; then
                  case "$body" in
                    *payload*) echo "took one message; working for $WORK_SECONDS second(s)"; sleep "$WORK_SECONDS" ;;
                    *) sleep 2 ;;
                  esac
                else
                  echo "no answer from RabbitMQ; trying again in 5 seconds"; sleep 5
                fi
              done
          env:
            - {name: QUEUE, value: %{queue|q}}
            - {name: WORK_SECONDS, value: %{work-seconds|q}}
            - {name: RABBITMQ_API, value: %{api|q}}
          resources:
            requests: {cpu: 10m, memory: 16Mi}
            limits: {memory: 64Mi}
          securityContext:
            allowPrivilegeEscalation: false
            readOnlyRootFilesystem: true
            capabilities:
              drop: ["ALL"]
          volumeMounts:
            - {name: rabbitmq, mountPath: /run/rabbitmq, readOnly: true}
      volumes:
        - name: rabbitmq
          secret:
            secretName: rabbitmq-connection
            items:
              - {key: curl-config, path: curl-config}
'@) -replace "`r", ''

function Invoke-Main {
    if (-not $Opt['image']) { $Opt['image'] = "$(Get-TkVal 'VER.images.curl')" }
    if (-not (Test-TkOk @('fn', 'tk_image_pinned', "$($Opt['image'])"))) {
        Invoke-TkFail @('8', "The image '$($Opt['image'])' has no fixed tag or digest. Pin it, never 'latest'.")
    }
    Invoke-TkLimit @("$($Opt['work-seconds'])", '--work-seconds', '60', '1')
    if (-not (Test-TkOk @('kn', 'get', 'secret', 'rabbitmq-connection', '-o', 'name'))) {
        if (-not $Opt['dry-run']) {
            Invoke-TkFail @('6', "Secret rabbitmq-connection is missing in namespace $(Get-TkVal 'NS'). It tells the worker where RabbitMQ is and how to sign in. Run install-rabbitmq --app-namespace $(Get-TkVal 'NS') first.")
        }
        Invoke-TkWarn @("Secret rabbitmq-connection does not exist in namespace $(Get-TkVal 'NS') yet; a real run would stop here (install-rabbitmq --app-namespace $(Get-TkVal 'NS')).")
    }
    $Opt['api'] = "http://rabbitmq.$(Get-TkVal 'CFG.MESSAGING_NAMESPACE').svc.$(Get-TkVal 'DOMAIN'):15672"
    Invoke-TkApply @($Tpl_queue_worker)
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("The worker creates the queue '$($Opt['queue'])' when it starts and then takes one message every $($Opt['work-seconds']) second(s).")
        Invoke-TkNote @("Next: create-trigger-authentication and create-scaled-object --type rabbitmq (run-keda-demo does both), then generate-queue-messages --namespace $(Get-TkVal 'NS') --queue $($Opt['queue']).")
    }
}

Start-Tk { Invoke-Main }
