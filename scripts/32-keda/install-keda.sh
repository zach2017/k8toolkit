#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# install-keda.sh - Install KEDA with its official Helm chart (operator, metrics API server, admission webhooks).
#
# Category  : 32-keda (KEDA (event-driven autoscaling))
# Operation : CHANGE (modifies resources)
# Help      : ./install-keda.sh --help
#
# Generated from registry/32-keda.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='install-keda'
TK_PURPOSE='Install KEDA with its official Helm chart (operator, metrics API server, admission webhooks).'
TK_DEPS='helm kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  install-keda  (version 1.0.0, category 32-keda)

PURPOSE
  Install KEDA with its official Helm chart (operator, metrics API server,
  admission webhooks).

SIMPLE EXPLANATION
  KEDA is the shift manager who watches the queue and calls in more
  cashiers. Installing it hires the manager; the rule sheets (ScaledObjects)
  come afterwards.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-keda.sh [OPTIONS]
  Windows       install-keda.bat [OPTIONS]
  PowerShell    .\install-keda.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --dry-run             Preview the change without applying it
  --values VALUE        Helm values file (repeatable)
  --chart-version VALUE Helm chart version (default: pinned in
                        config/versions.yaml)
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
    ./install-keda.sh --dry-run
    ./install-keda.sh
    ./install-keda.sh --profile kind --timeout 10m
  Windows
    install-keda.bat --dry-run
    install-keda.bat
    install-keda.bat --profile kind --timeout 10m

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl create namespace <keda_namespace> --dry-run=client -o yaml | kubectl apply -f -
  helm upgrade --install <pinned keda chart from config/versions.yaml> --wait

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: required (cluster-admin or equivalent).
  If AKS manages KEDA (the KEDA add-on), this script stops with exit code 17
  instead of touching it. Enable, upgrade and disable the add-on with az aks
  update.
  Settings: config/values/keda.yaml (small resource requests, KEDA's own
  Prometheus metrics switched on).
  KEDA registers the external metrics API (external.metrics.k8s.io). A
  cluster can have only ONE provider of that API.
  Running it again is safe (helm upgrade --install).

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get, create, patch namespace
  everything the chart creates (namespace admin; cluster-admin when it
  installs CRDs or cluster roles)
  get, create, update secrets (Helm release records)

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  check-keda-prerequisites, get-keda-status, create-scaled-object,
  install-keda-scaling, uninstall-keda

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
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg values multi '' 'file' 0 'Helm values file (repeatable)'
tk_arg chart-version value '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  if tk_ok fn tk_component_managed keda; then
    tk_fail 17 'AKS manages KEDA in this cluster (the KEDA add-on). Not installing a second one. See get-aks-keda-status.'
  fi
  tk_censure "Namespace $(tk_value 'CFG.KEDA_NAMESPACE')" namespace "$(tk_value 'CFG.KEDA_NAMESPACE')"
  tk_helm_component keda
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note 'Next: get-keda-status, then install-keda-scaling or create-scaled-object.'
  fi
}

tk_run main
