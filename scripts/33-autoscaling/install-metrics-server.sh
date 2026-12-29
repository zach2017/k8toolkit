#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# install-metrics-server.sh - Install Metrics Server, the source of CPU and memory numbers for 'kubectl top' and for CPU or memory based autoscaling.
#
# Category  : 33-autoscaling (Autoscaling and load tests)
# Operation : CHANGE (modifies resources)
# Help      : ./install-metrics-server.sh --help
#
# Generated from registry/33-autoscaling.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='install-metrics-server'
TK_PURPOSE='Install Metrics Server, the source of CPU and memory numbers for '\''kubectl top'\'' and for CPU or memory based autoscaling.'
TK_DEPS='helm kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  install-metrics-server  (version 1.0.0, category 33-autoscaling)

PURPOSE
  Install Metrics Server, the source of CPU and memory numbers for 'kubectl
  top' and for CPU or memory based autoscaling.

SIMPLE EXPLANATION
  Autoscaling is like opening more tills when the queues grow and closing
  them again when the store is quiet. This script installs the pinned
  version of the autoscaling rules with Helm and waits until it is ready.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-metrics-server.sh [OPTIONS]
  Windows       install-metrics-server.bat [OPTIONS]
  PowerShell    .\install-metrics-server.ps1 [OPTIONS]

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
    ./install-metrics-server.sh --dry-run
    ./install-metrics-server.sh --profile kind
  Windows
    install-metrics-server.bat --dry-run
    install-metrics-server.bat --profile kind

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get apiservice v1beta1.metrics.k8s.io -o name
  kubectl get apiservice v1beta1.metrics.k8s.io -o go-template=<fields>
  helm status <release> --namespace=kube-system --output=json
  helm upgrade --install <pinned metrics_server chart from config/versions.yaml> --wait

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: required (cluster-admin or equivalent).
  AKS and most managed clusters already include Metrics Server: the script
  then stops with exit code 17 and changes nothing.
  On Kind and Docker Desktop the kubelet certificates cannot be verified, so
  config/values/metrics_server.kind.yaml adds --kubelet-insecure-tls FOR
  LOCAL CLUSTERS ONLY.
  Installed into kube-system, where the chart expects to run.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get, list apiservice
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
  check-metrics-api, get-resource-metrics, create-hpa, check-metrics-server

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
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg values multi '' 'file' 0 'Helm values file (repeatable)'
tk_arg chart-version value '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  if tk_ok k get apiservice v1beta1.metrics.k8s.io -o name; then
    OPT_OWNER="$(tk_get_try ctpl '{{with .spec.service}}{{.namespace}}/{{.name}}{{end}}' apiservice v1beta1.metrics.k8s.io)"
    if [ "${OPT_OWNER}" != kube-system/metrics-server ]; then
      tk_fail 17 "The metrics API is already served by ${OPT_OWNER}. Not installing a second provider."
    fi
    OPT_REL="$(tk_get_try h status "$(tk_value 'VER.metrics_server.release')" --namespace=kube-system --output=json)"
    if [ -z "${OPT_REL}" ]; then
      tk_fail 17 'A metrics-server already exists in kube-system but was not installed by this toolkit (AKS, Docker Desktop add-ons and others ship their own). Nothing to do.'
    fi
  fi
  tk_helm_component metrics_server
}

tk_run main
