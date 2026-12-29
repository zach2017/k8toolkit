#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# consume-queue-messages.sh - Take demonstration messages out of a RabbitMQ queue (and show what is left), to let a queue-driven autoscaler scale back.
#
# Category  : 33-autoscaling (Autoscaling and load tests)
# Operation : CHANGE (modifies resources)
# Help      : ./consume-queue-messages.sh --help
#
# Generated from registry/33-autoscaling.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='consume-queue-messages'
TK_PURPOSE='Take demonstration messages out of a RabbitMQ queue (and show what is left), to let a queue-driven autoscaler scale back.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  consume-queue-messages  (version 1.0.0, category 33-autoscaling)

PURPOSE
  Take demonstration messages out of a RabbitMQ queue (and show what is
  left), to let a queue-driven autoscaler scale back.

SIMPLE EXPLANATION
  Autoscaling is like opening more tills when the queues grow and closing
  them again when the store is quiet. This script takes messages off a
  queue.

WHEN TO USE
  - You want to see the queue shrink.

USAGE
  Linux/macOS   ./consume-queue-messages.sh [OPTIONS]
  Windows       consume-queue-messages.bat [OPTIONS]
  PowerShell    .\consume-queue-messages.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --queue VALUE         Queue name [default: orders]
  --count VALUE         Number of messages to take (limit 1000) [default:
                        20]
  --from-pod VALUE      Test pod that calls RabbitMQ (deploy-curl-test-pod)
                        [default: profile TEST_POD_NAME]
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text (default: profile value, else
                        text)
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
    ./consume-queue-messages.sh --namespace demo --queue orders --count 20
  Windows
    consume-queue-messages.bat --namespace demo --queue orders --count 20

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  This stands in for a worker when no consumer application is deployed. With
  the demonstration worker running, the worker empties the queue itself.
  Taken messages are removed for good.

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
  generate-queue-messages, verify-scale-down, verify-scale-to-zero,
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
  https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/
  https://kubernetes.io/docs/tasks/debug/debug-cluster/resource-metrics-pipeline/
  https://keda.sh/docs/latest/concepts/scaling-deployments/
============================================================
TK_HELP_EOF

tk_begin
tk_arg queue value 'orders' 'str' 0 'Queue name'
tk_arg count value '20' 'posint' 0 'Number of messages to take (limit 1000)'
tk_arg from-pod value '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod that calls RabbitMQ (deploy-curl-test-pod)'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  tk_limit "${OPT_COUNT}" --count 1000 1
  tk_print fn tk_rabbit "$(tk_value 'NS')" "${OPT_FROM_POD}" consume "${OPT_QUEUE}" "${OPT_COUNT}"
  tk_note 'Taken messages are acknowledged and gone. Queue state:'
  tk_print fn tk_rabbit "$(tk_value 'NS')" "${OPT_FROM_POD}" depth "${OPT_QUEUE}"
}

tk_run main
