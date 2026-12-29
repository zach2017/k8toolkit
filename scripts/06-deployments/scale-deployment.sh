#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# scale-deployment.sh - Set the number of replicas of a Deployment.
#
# Category  : 06-deployments (Deployments and Workloads)
# Operation : CHANGE (modifies resources)
# Help      : ./scale-deployment.sh --help
#
# Generated from registry/06-deployments.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='scale-deployment'
TK_PURPOSE='Set the number of replicas of a Deployment.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  scale-deployment  (version 1.0.0, category 06-deployments)

PURPOSE
  Set the number of replicas of a Deployment.

SIMPLE EXPLANATION
  A Deployment is like the staffing plan for one counter: it says how many
  employees should be working and which uniform (image) they wear. This
  script changes how many copies are running.

WHEN TO USE
  - Load went up or down.

USAGE
  Linux/macOS   ./scale-deployment.sh --name VALUE --replicas VALUE [OPTIONS]
  Windows       scale-deployment.bat --name VALUE --replicas VALUE [OPTIONS]
  PowerShell    .\scale-deployment.ps1 --name VALUE --replicas VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Deployment name
  --replicas VALUE      Number of replicas

OPTIONAL ARGUMENTS
  --wait                Wait until the new replica count is ready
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
    ./scale-deployment.sh --namespace demo --name grocery-api --replicas 3
    ./scale-deployment.sh --namespace demo --name grocery-api --replicas 3 --dry-run
  Windows
    scale-deployment.bat --namespace demo --name grocery-api --replicas 3
    scale-deployment.bat --namespace demo --name grocery-api --replicas 3 --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get horizontalpodautoscalers -o go-template=<fields>
  kubectl get scaledobject.keda.sh <name> -o name
  kubectl scale deployment/<name> --replicas=<replicas> (adds --dry-run=server with --dry-run)
  kubectl rollout status deployment/<name> --timeout=<timeout>s

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.
  A HorizontalPodAutoscaler or KEDA ScaledObject that targets the Deployment
  will change the replica count again. Change the autoscaler instead.
  Helm-managed applications: change replicaCount with upgrade-helm-chart so
  the next upgrade does not revert it.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list horizontalpodautoscalers
  get, list scaledobject
  patch deployment/scale
  get, watch deployment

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
  get-deployment-replicas, get-hpa, pause-scaled-object, watch-replica-count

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
  docs/02-Kubernetes-Basics.md
  https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
  https://kubernetes.io/docs/concepts/workloads/controllers/job/
  https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value '' 'k8sname' 1 'Deployment name'
tk_arg replicas value '' 'int' 1 'Number of replicas'
tk_arg wait flag '' '' 0 'Wait until the new replica count is ready'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_hpa_for <<'TK_BLOCK_EOF' || true
{{range .items}}{{if eq .spec.scaleTargetRef.kind "Deployment"}}{{.spec.scaleTargetRef.name}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_hpa_for="${TPL_hpa_for%$'\n'}"

main() {
  OPT_HPA="$(tk_get_try tpl "${TPL_hpa_for}" horizontalpodautoscalers)"
  if tk_ok kn get scaledobject.keda.sh "${OPT_NAME}" -o name; then
    tk_warn "A KEDA ScaledObject named '${OPT_NAME}' exists. KEDA will change the replica count again; pause it first (pause-scaled-object)."
  fi
  if [ "${OPT_REPLICAS}" = 0 ]; then
    tk_note 'Scaling to 0 stops the application completely until it is scaled up again.'
  fi
  tk_mutate "Scale deployment/${OPT_NAME} to ${OPT_REPLICAS} replica(s)" scale "deployment/${OPT_NAME}" "--replicas=${OPT_REPLICAS}"
  if [ -n "${OPT_HPA}" ]; then
    tk_note "HorizontalPodAutoscalers in this namespace target: ${OPT_HPA}. An autoscaler overrides manual scaling."
  fi
  if [ -n "${OPT_WAIT}" ] && [ -z "${OPT_DRY_RUN}" ]; then
    tk_rollout_wait "deployment/${OPT_NAME}"
  fi
}

tk_run main
