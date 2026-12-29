#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# enable-istio-tracing.sh - Tell the Istio sidecars (of one namespace, or the whole mesh) to record traces and send them to the tracing backend.
#
# Category  : 37-tracing (Distributed tracing (Jaeger and OpenTelemetry))
# Operation : CHANGE (modifies resources)
# Help      : ./enable-istio-tracing.sh --help
#
# Generated from registry/37-tracing.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='enable-istio-tracing'
TK_PURPOSE='Tell the Istio sidecars (of one namespace, or the whole mesh) to record traces and send them to the tracing backend.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  enable-istio-tracing  (version 1.0.0, category 37-tracing)

PURPOSE
  Tell the Istio sidecars (of one namespace, or the whole mesh) to record
  traces and send them to the tracing backend.

SIMPLE EXPLANATION
  Tracing is like following one customer's receipt through the store:
  entrance, bakery, till - with the time spent at each stop. This script
  switches a feature on for the traces.

WHEN TO USE
  - You are ready to start using the feature.

USAGE
  Linux/macOS   ./enable-istio-tracing.sh [OPTIONS]
  Windows       enable-istio-tracing.bat [OPTIONS]
  PowerShell    .\enable-istio-tracing.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --sampling VALUE      Share of requests to record, in percent (0-100)
                        [default: 10]
  --provider VALUE      Name of the tracing provider in Istio's mesh
                        configuration [default: otel-tracing]
  --mesh-wide           Apply to the whole mesh instead of one namespace
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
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
    ./enable-istio-tracing.sh --namespace demo --dry-run
    ./enable-istio-tracing.sh --namespace demo --sampling 100
    ./enable-istio-tracing.sh --mesh-wide --sampling 1
  Windows
    enable-istio-tracing.bat --namespace demo --dry-run
    enable-istio-tracing.bat --namespace demo --sampling 100
    enable-istio-tracing.bat --mesh-wide --sampling 1

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get configmap istio --namespace=<istio_namespace> -o go-template=<fields>
  kubectl apply -f <generated manifest: Telemetry>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  This creates an Istio Telemetry object: 'tracing' in the chosen namespace,
  or 'mesh-default' in the Istio root namespace with --mesh-wide.
  Sampling 100 records every request: fine for a demonstration, expensive in
  production. Start with 1 on busy systems.
  Sidecars alone give you one short trace per hop. Only the application can
  connect them, by passing the 'traceparent' header on with its outgoing
  calls: configure-java-tracing does that for the Java applications.
  On AKS with the Istio add-on the mesh configuration lives in the ConfigMap
  istio-shared-configmap-REVISION; define the provider there as Microsoft
  documents.
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch telemetry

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
  disable-istio-tracing, configure-java-tracing, check-distributed-tracing,
  install-jaeger, upgrade-istiod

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
  docs/29-Kiali-and-Tracing.md
  https://www.jaegertracing.io/docs/latest/
  https://opentelemetry.io/docs/platforms/kubernetes/operator/automatic/
  https://istio.io/latest/docs/tasks/observability/distributed-tracing/opentelemetry/
  https://www.w3.org/TR/trace-context/
============================================================
TK_HELP_EOF

tk_begin
tk_arg sampling value '10' 'int' 0 'Share of requests to record, in percent (0-100)'
tk_arg provider value 'otel-tracing' 'str' 0 'Name of the tracing provider in Istio'\''s mesh configuration'
tk_arg mesh-wide flag '' '' 0 'Apply to the whole mesh instead of one namespace'
tk_arg namespace value '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_telemetry <<'TK_BLOCK_EOF' || true
apiVersion: telemetry.istio.io/v1
kind: Telemetry
metadata:
  name: %{tname}
  namespace: %{tns}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  tracing:
    - providers:
        - name: %{provider}
      randomSamplingPercentage: %{sampling|int}
TK_BLOCK_EOF
TPL_telemetry="${TPL_telemetry%$'\n'}"

main() {
  tk_limit "${OPT_SAMPLING}" --sampling 100 0
  OPT_HIT="$(tk_get_try grep "name: *${OPT_PROVIDER}( |\$)" ctpl '{{.data.mesh}}' configmap istio "--namespace=$(tk_value 'CFG.ISTIO_NAMESPACE')")"
  if [ -z "${OPT_HIT}" ]; then
    tk_fail 6 "Istio's mesh configuration has no tracing provider named '${OPT_PROVIDER}' (ConfigMap istio in namespace $(tk_value 'CFG.ISTIO_NAMESPACE')). The toolkit defines it in config/values/istiod.yaml: run upgrade-istiod, then try again."
  fi
  OPT_TNS="$(tk_value 'NS')"
  OPT_TNAME=tracing
  if [ -n "${OPT_MESH_WIDE}" ]; then
    OPT_TNS="$(tk_value 'CFG.ISTIO_NAMESPACE')"
    OPT_TNAME=mesh-default
  fi
  tk_capply "${TPL_telemetry}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note 'Sidecars pick the setting up within seconds; no restart is needed. Send a few requests, then look: check-distributed-tracing, port-forward-jaeger.'
  fi
}

tk_run main
