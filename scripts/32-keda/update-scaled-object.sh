#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# update-scaled-object.sh - Change the limits and timing of a ScaledObject (replica limits, polling interval, cooldown).
#
# Category  : 32-keda (KEDA (event-driven autoscaling))
# Operation : CHANGE (modifies resources)
# Help      : ./update-scaled-object.sh --help
#
# Generated from registry/32-keda.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='update-scaled-object'
TK_PURPOSE='Change the limits and timing of a ScaledObject (replica limits, polling interval, cooldown).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  update-scaled-object  (version 1.0.0, category 32-keda)

PURPOSE
  Change the limits and timing of a ScaledObject (replica limits, polling
  interval, cooldown).

SIMPLE EXPLANATION
  KEDA is like the supervisor who calls extra cashiers when the queue gets
  long and sends them home when it is quiet - even down to zero. This script
  changes existing KEDA components.

WHEN TO USE
  - A setting must change.

USAGE
  Linux/macOS   ./update-scaled-object.sh --name VALUE --min-replicas VALUE --max-replicas VALUE [OPTIONS]
  Windows       update-scaled-object.bat --name VALUE --min-replicas VALUE --max-replicas VALUE [OPTIONS]
  PowerShell    .\update-scaled-object.ps1 --name VALUE --min-replicas VALUE --max-replicas VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the ScaledObject
  --min-replicas VALUE  Fewest replicas
  --max-replicas VALUE  Most replicas

OPTIONAL ARGUMENTS
  --polling-interval VALUE
                        Seconds between checks of the trigger [default: 15]
  --cooldown-period VALUE
                        Seconds before scaling to zero [default: 60]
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
    ./update-scaled-object.sh --namespace demo --name java-api-server --min-replicas 1 --max-replicas 8 --dry-run
    ./update-scaled-object.sh --namespace demo --name queue-worker --min-replicas 0 --max-replicas 10 --cooldown-period 120
  Windows
    update-scaled-object.bat --namespace demo --name java-api-server --min-replicas 1 --max-replicas 8 --dry-run
    update-scaled-object.bat --namespace demo --name queue-worker --min-replicas 0 --max-replicas 10 --cooldown-period 120

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl patch scaledobjects.keda.sh <name> --type=merge --patch-file=<tmp>/so-patch.json (adds
  --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Triggers are not changed here; run create-scaled-object again with the new
  trigger settings.
  A ScaledObject installed by helm/keda-scaling is set back by the next
  'helm upgrade': change the values file instead.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  patch scaledobjects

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
  describe-scaled-object, create-scaled-object, check-keda-scaler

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
TK_HELP_EOF

tk_begin
tk_arg name value '' 'k8sname' 1 'Name of the ScaledObject'
tk_arg min-replicas value '' 'int' 1 'Fewest replicas'
tk_arg max-replicas value '' 'posint' 1 'Most replicas'
tk_arg polling-interval value '15' 'posint' 0 'Seconds between checks of the trigger'
tk_arg cooldown-period value '60' 'posint' 0 'Seconds before scaling to zero'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_so_patch <<'TK_BLOCK_EOF' || true
{"spec": {"minReplicaCount": %{min-replicas|int}, "maxReplicaCount": %{max-replicas|int}, "pollingInterval": %{polling-interval|int}, "cooldownPeriod": %{cooldown-period|int}}}
TK_BLOCK_EOF
TPL_so_patch="${TPL_so_patch%$'\n'}"

main() {
  tk_render_to "$(tk_value 'TMP')/so-patch.json" "${TPL_so_patch}"
  tk_mutate "Set ScaledObject ${OPT_NAME}: ${OPT_MIN_REPLICAS}-${OPT_MAX_REPLICAS} replicas, polling ${OPT_POLLING_INTERVAL}s, cooldown ${OPT_COOLDOWN_PERIOD}s" patch scaledobjects.keda.sh "${OPT_NAME}" --type=merge "--patch-file=$(tk_value 'TMP')/so-patch.json"
}

tk_run main
