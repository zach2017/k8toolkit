#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# configure-kiali.sh - Point Kiali at Prometheus, Grafana and Jaeger (re-applies the Helm release with the new addresses).
#
# Category  : 36-kiali (Kiali (service mesh console))
# Operation : CHANGE (modifies resources)
# Help      : ./configure-kiali.sh --help
#
# Generated from registry/36-kiali.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='configure-kiali'
TK_PURPOSE='Point Kiali at Prometheus, Grafana and Jaeger (re-applies the Helm release with the new addresses).'
TK_DEPS='helm kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  configure-kiali  (version 1.0.0, category 36-kiali)

PURPOSE
  Point Kiali at Prometheus, Grafana and Jaeger (re-applies the Helm release
  with the new addresses).

SIMPLE EXPLANATION
  Kiali is like a live floor plan of the store that shows which departments
  are talking to each other. This script sets up the Kiali views so the
  parts of the platform work together.

WHEN TO USE
  - After installing a component.
  - When wiring two components together.

USAGE
  Linux/macOS   ./configure-kiali.sh [OPTIONS]
  Windows       configure-kiali.bat [OPTIONS]
  PowerShell    .\configure-kiali.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --prometheus-address VALUE
                        Address of Prometheus inside the cluster
  --grafana-address VALUE
                        Address of Grafana inside the cluster
  --tracing-address VALUE
                        Address of the Jaeger query service inside the
                        cluster; switches tracing on
  --no-tracing          Switch the tracing integration off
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
    ./configure-kiali.sh --tracing-address http://jaeger.monitoring.svc.cluster.local:16686 --dry-run
    ./configure-kiali.sh --prometheus-address http://prometheus-operated.monitoring.svc.cluster.local:9090 --grafana-address http://monitoring-grafana.monitoring.svc.cluster.local:80
  Windows
    configure-kiali.bat --tracing-address http://jaeger.monitoring.svc.cluster.local:16686 --dry-run
    configure-kiali.bat --prometheus-address http://prometheus-operated.monitoring.svc.cluster.local:9090 --grafana-address http://monitoring-grafana.monitoring.svc.cluster.local:80

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm status <release> --namespace=<istio_namespace>
  helm upgrade --install <pinned kiali chart from config/versions.yaml> --wait --reuse-values
  [--set=external_services.prometheus.url=<prometheus-address>]
  [--set=external_services.grafana.internal_url=<grafana-address>]
  [--set=external_services.tracing.internal_url=<tracing-address>]
  [--set=external_services.tracing.use_grpc=false] [<ton>] [<toff>]

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Only the addresses you pass are changed; everything else keeps its value
  (--reuse-values).
  These are addresses for Kiali's own pod, so use cluster-internal names
  (SERVICE.NAMESPACE.svc.cluster.local).
  Permanent settings belong in config/values/kiali.yaml, so that the next
  installation has them too.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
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
  get-kiali-status, install-kiali, install-jaeger, get-jaeger-status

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
  https://kiali.io/docs/installation/installation-guide/install-with-helm/
  https://kiali.io/docs/configuration/authentication/token/
  https://kiali.io/docs/configuration/p8s-jaeger-grafana/
============================================================
TK_HELP_EOF

tk_begin
tk_arg prometheus-address value '' 'url' 0 'Address of Prometheus inside the cluster'
tk_arg grafana-address value '' 'url' 0 'Address of Grafana inside the cluster'
tk_arg tracing-address value '' 'url' 0 'Address of the Jaeger query service inside the cluster; switches tracing on'
tk_arg no-tracing flag '' '' 0 'Switch the tracing integration off'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg values multi '' 'file' 0 'Helm values file (repeatable)'
tk_arg chart-version value '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  local a
  if ! tk_ok h status "$(tk_value 'VER.kiali.release')" "--namespace=$(tk_value 'CFG.ISTIO_NAMESPACE')"; then
    tk_fail 6 "Kiali is not installed (no release '$(tk_value 'VER.kiali.release')' in namespace $(tk_value 'CFG.ISTIO_NAMESPACE')). Run install-kiali first."
  fi
  if [ -n "${OPT_TRACING_ADDRESS}" ] && [ -n "${OPT_NO_TRACING}" ]; then
    tk_fail 2 'Use --tracing-address or --no-tracing, not both.'
  fi
  OPT_TON=''
  OPT_TOFF=''
  if [ -n "${OPT_TRACING_ADDRESS}" ]; then
    OPT_TON=--set=external_services.tracing.enabled=true
  fi
  if [ -n "${OPT_NO_TRACING}" ]; then
    OPT_TOFF=--set=external_services.tracing.enabled=false
  fi
  a=(kiali --reuse-values)
  [ -n "${OPT_PROMETHEUS_ADDRESS}" ] && a+=("--set=external_services.prometheus.url=${OPT_PROMETHEUS_ADDRESS}")
  [ -n "${OPT_GRAFANA_ADDRESS}" ] && a+=("--set=external_services.grafana.internal_url=${OPT_GRAFANA_ADDRESS}")
  [ -n "${OPT_TRACING_ADDRESS}" ] && a+=("--set=external_services.tracing.internal_url=${OPT_TRACING_ADDRESS}")
  [ -n "${OPT_TRACING_ADDRESS}" ] && a+=(--set=external_services.tracing.use_grpc=false)
  [ -n "${OPT_TRACING_ADDRESS}" ] && a+=("${OPT_TON}")
  [ -n "${OPT_NO_TRACING}" ] && a+=("${OPT_TOFF}")
  tk_helm_component "${a[@]}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note 'Kiali restarts with the new settings: get-kiali-status'
  fi
}

tk_run main
