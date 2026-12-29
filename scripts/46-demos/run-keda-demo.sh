#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# run-keda-demo.sh - Install KEDA (or reuse it) and set up two autoscaling demonstrations - an event-driven one with a RabbitMQ queue that scales from zero, and one for java-api-server.
#
# Category  : 46-demos (Demonstrations)
# Operation : CHANGE (modifies resources)
# Help      : ./run-keda-demo.sh --help
#
# Generated from registry/46-demos.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='run-keda-demo'
TK_PURPOSE='Install KEDA (or reuse it) and set up two autoscaling demonstrations - an event-driven one with a RabbitMQ queue that scales from zero, and one for java-api-server.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  run-keda-demo  (version 1.0.0, category 46-demos)

PURPOSE
  Install KEDA (or reuse it) and set up two autoscaling demonstrations - an
  event-driven one with a RabbitMQ queue that scales from zero, and one for
  java-api-server.

SIMPLE EXPLANATION
  A grocery store opens more checkouts when the queue grows and closes them
  when it is quiet. KEDA is the store manager who watches the queue
  (messages waiting, requests per second) and decides how many checkouts
  (pods) are open. In the queue demonstration the store even closes every
  checkout when nobody waits, and opens the first one when a customer
  arrives.

WHEN TO USE
  - You want the whole flow, not a single task.

USAGE
  Linux/macOS   ./run-keda-demo.sh [OPTIONS]
  Windows       run-keda-demo.bat [OPTIONS]
  PowerShell    .\run-keda-demo.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --skip-queue          Leave out the RabbitMQ queue demonstration
  --queue VALUE         Name of the demonstration queue [default: orders]
  --start-at VALUE      Begin at this step id
  --stop-after VALUE    Stop after this step id
  --skip VALUE          Comma-separated step ids to skip
  --resume              Skip steps that already completed
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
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
    ./run-keda-demo.sh --namespace demo --profile kind --dry-run
    ./run-keda-demo.sh --namespace demo --profile kind
    ./run-keda-demo.sh --namespace demo --skip-queue
  Windows
    run-keda-demo.bat --namespace demo --profile kind --dry-run
    run-keda-demo.bat --namespace demo --profile kind
    run-keda-demo.bat --namespace demo --skip-queue

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  step detect: detect-keda-installation
  kubectl get customresourcedefinition scaledobjects.keda.sh -o name
  step keda: install-keda
  step namespace: create-namespace --namespace <ns>
  kubectl get deployment rabbitmq --namespace=<messaging_namespace> -o name
  step queue-secret: install-rabbitmq --app-namespace <ns>
  step rabbitmq: install-rabbitmq --app-namespace <ns>
  kubectl get namespace <ns> -o name
  step worker: deploy-queue-worker --namespace <ns> --queue <queue>
  kubectl get deployment queue-worker --namespace=<ns> -o name
  step queue-auth: create-trigger-authentication --namespace <ns> --name rabbitmq-auth --secret
  rabbitmq-connection --parameter host=host
  step queue-scaler: create-scaled-object --namespace <ns> --name queue-worker --type rabbitmq
  --queue-name <queue> --trigger-auth rabbitmq-auth --threshold 5 --min-replicas 0 --max-replicas 5
  --polling-interval 15 --cooldown-period 60
  kubectl wait --for=condition=Ready scaledobject.keda.sh/queue-worker --namespace=<ns>
  --timeout=<timeout>s
  step queue-verify: check-keda-scaler --namespace <ns> --name queue-worker
  ... and 5 more command(s); use --debug to see them all.

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Stopped by an error? Fix it and run the same command with --resume.
  --start-at ID, --stop-after ID and --skip ID,ID choose steps; the step IDs
  are shown in square brackets.
  Components that are already installed are reused and not recorded as part
  of the demonstration; cleanup-demo will not remove them.
  --dry-run passes through every step: nothing is changed.
  The queue demonstration needs nothing but KEDA: a small RabbitMQ
  (install-rabbitmq), a worker (deploy-queue-worker) and a ScaledObject with
  minReplicaCount 0, maxReplicaCount 5, pollingInterval 15 and
  cooldownPeriod 60. An empty queue means zero pods.
  Scaling from zero works here because KEDA itself looks at the queue. CPU
  or memory could never wake the worker: with no pod there is nothing to
  measure.
  The rule for java-api-server scales on requests per second measured by
  Istio and read from Prometheus (run-monitoring-demo); a CPU trigger is the
  fallback. It is set up only when java-api-server is deployed.
  A workload is ruled by ONE autoscaler: the script stops when a separate
  HPA already scales java-api-server.
  On AKS with the managed KEDA add-on nothing is installed twice.
  Remove the queue demonstration with cleanup-complete-demo (worker and
  scaling objects) and uninstall-rabbitmq.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list customresourcedefinition
  get, list deployment
  get, list namespace
  get, watch scaledobject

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
  run-complete-demo, install-keda, install-rabbitmq, deploy-queue-worker,
  install-keda-scaling, watch-keda-scaling, generate-queue-messages,
  verify-scale-to-zero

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
  docs/45-Hands-On-Labs.md
  https://kubernetes.io/docs/concepts/overview/
  https://istio.io/latest/docs/setup/getting-started/
  https://www.keycloak.org/getting-started/getting-started-kube
============================================================
TK_HELP_EOF

tk_begin
tk_arg skip-queue flag '' '' 0 'Leave out the RabbitMQ queue demonstration'
tk_arg queue value 'orders' 'name' 0 'Name of the demonstration queue'
tk_arg start-at value '' 'name' 0 'Begin at this step id'
tk_arg stop-after value '' 'name' 0 'Stop after this step id'
tk_arg skip value '' 'str' 0 'Comma-separated step ids to skip'
tk_arg resume flag '' '' 0 'Skip steps that already completed'
tk_arg namespace value '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg yes flag '' '' 0 'Confirm an authorized change without prompting'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  tk_steps_begin keda
  tk_step detect 'Look for an existing KEDA' detect-keda-installation
  OPT_KEDAHERE=true
  if tk_ok k get customresourcedefinition scaledobjects.keda.sh -o name; then
    tk_note 'KEDA is already installed (or managed by AKS): it is reused.'
  else
    tk_step keda 'Install KEDA' install-keda
    if [ -n "${OPT_DRY_RUN}" ]; then
      OPT_KEDAHERE=''
    fi
  fi
  if [ -z "${OPT_SKIP_QUEUE}" ]; then
    tk_note 'Part 1: event-driven scaling with a queue (0 to 5 pods).'
    tk_step namespace "Create the namespace $(tk_value 'NS')" create-namespace --namespace "$(tk_value 'NS')"
    if tk_ok k get deployment rabbitmq "--namespace=$(tk_value 'CFG.MESSAGING_NAMESPACE')" -o name; then
      tk_note 'The demonstration RabbitMQ exists already: it is reused.'
      tk_step queue-secret "Write the connection Secret for namespace $(tk_value 'NS')" install-rabbitmq --app-namespace "$(tk_value 'NS')"
    else
      tk_step rabbitmq 'Install a small RabbitMQ for the demonstration' install-rabbitmq --app-namespace "$(tk_value 'NS')"
    fi
    OPT_NSHERE=true
    if ! tk_ok k get namespace "$(tk_value 'NS')" -o name; then
      OPT_NSHERE=''
    fi
    if [ -n "${OPT_NSHERE}" ]; then
      tk_step worker 'Deploy the demonstration worker' deploy-queue-worker --namespace "$(tk_value 'NS')" --queue "${OPT_QUEUE}"
    fi
    OPT_READY=true
    if [ -z "${OPT_NSHERE}" ] || [ -z "${OPT_KEDAHERE}" ]; then
      OPT_READY=''
    fi
    if [ -n "${OPT_DRY_RUN}" ]; then
      if ! tk_ok k get deployment queue-worker "--namespace=$(tk_value 'NS')" -o name; then
        OPT_READY=''
      fi
    fi
    if [ -n "${OPT_READY}" ]; then
      tk_step queue-auth 'Tell KEDA where the queue'\''s credentials are' create-trigger-authentication --namespace "$(tk_value 'NS')" --name rabbitmq-auth --secret rabbitmq-connection --parameter host=host
      tk_step queue-scaler 'Scale the worker by queue length: 0 to 5 pods, checked every 15 seconds, back to zero after 60 quiet seconds' create-scaled-object --namespace "$(tk_value 'NS')" --name queue-worker --type rabbitmq --queue-name "${OPT_QUEUE}" --trigger-auth rabbitmq-auth --threshold 5 --min-replicas 0 --max-replicas 5 --polling-interval 15 --cooldown-period 60
    else
      tk_note 'PREVIEW ONLY: KEDA, the namespace or the worker does not exist yet, so the API server cannot check the scaling objects. A real run continues with create-trigger-authentication and create-scaled-object (queue-worker: 0 to 5 pods, checked every 15 seconds, back to zero after 60 quiet seconds).'
    fi
    if [ -z "${OPT_DRY_RUN}" ]; then
      tk_note "Waiting until KEDA has accepted the ScaledObject (at most ${OPT_TIMEOUT} seconds) ..."
      tk_cwait --for=condition=Ready scaledobject.keda.sh/queue-worker "--namespace=$(tk_value 'NS')"
      tk_step queue-verify 'Check the queue scaler' check-keda-scaler --namespace "$(tk_value 'NS')" --name queue-worker
    fi
  fi
  OPT_APIHERE=''
  if tk_ok k get deployment java-api-server "--namespace=$(tk_value 'NS')" -o name; then
    OPT_APIHERE=true
    tk_note 'Part 2: scaling java-api-server by requests per second.'
    tk_step target 'Check that no other autoscaler rules the workload' check-scaling-target --namespace "$(tk_value 'NS')" --deployment java-api-server
    if [ -n "${OPT_KEDAHERE}" ]; then
      tk_step scaling 'Install the scaling rules' install-keda-scaling --namespace "$(tk_value 'NS')"
    else
      tk_note 'PREVIEW ONLY: KEDA is not installed yet, so the API server cannot check the scaling rules. A real run continues with install-keda-scaling.'
    fi
    if [ -z "${OPT_DRY_RUN}" ]; then
      tk_note "Waiting until KEDA has accepted the ScaledObject (at most ${OPT_TIMEOUT} seconds) ..."
      tk_cwait --for=condition=Ready scaledobject.keda.sh/java-api-server "--namespace=$(tk_value 'NS')"
      tk_step verify 'Check the scaler' check-keda-scaler --namespace "$(tk_value 'NS')" --name java-api-server
    fi
  else
    if [ -n "${OPT_SKIP_QUEUE}" ]; then
      tk_fail 6 "java-api-server is not deployed in namespace $(tk_value 'NS'); its scaling rules need it. Run run-sso-demo (or deploy-java-api-server) first, or leave out --skip-queue to run the queue demonstration."
    fi
    tk_note "java-api-server is not deployed in namespace $(tk_value 'NS'): its scaling rules are skipped. Deploy it (run-sso-demo or deploy-java-api-server) and run this script again to add them."
  fi
  tk_steps_end
  if [ -z "${OPT_DRY_RUN}" ]; then
    if [ -z "${OPT_SKIP_QUEUE}" ]; then
      tk_note 'Watch the queue demonstration (nothing is sent automatically):'
      tk_note "  1. watch-keda-scaling --namespace $(tk_value 'NS')"
      tk_note "  2. In a second terminal: deploy-curl-test-pod --namespace $(tk_value 'NS'), then generate-queue-messages --namespace $(tk_value 'NS') --queue ${OPT_QUEUE} --count 100"
      tk_note "  3. verify-scale-up --namespace $(tk_value 'NS') --deployment queue-worker"
      tk_note "  4. About a minute after the queue is empty: verify-scale-to-zero --namespace $(tk_value 'NS') --deployment queue-worker"
    fi
    if [ -n "${OPT_APIHERE}" ]; then
      tk_note "Watch java-api-server scale: watch-keda-scaling --namespace $(tk_value 'NS') in one terminal, generate-http-traffic --namespace $(tk_value 'NS') --service java-api-server --path /api/hello --yes in another."
    fi
    tk_note 'Load is never started automatically.'
  fi
}

tk_run main
