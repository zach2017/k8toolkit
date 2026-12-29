#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# install-postgresql.sh - Install PostgreSQL with the toolkit's Helm chart (or upgrade it when it is already installed).
#
# Category  : 28-postgresql (PostgreSQL (database for Keycloak))
# Operation : CHANGE (modifies resources)
# Help      : ./install-postgresql.sh --help
#
# Generated from registry/28-postgresql.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='install-postgresql'
TK_PURPOSE='Install PostgreSQL with the toolkit'\''s Helm chart (or upgrade it when it is already installed).'
TK_DEPS='helm kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  install-postgresql  (version 1.0.0, category 28-postgresql)

PURPOSE
  Install PostgreSQL with the toolkit's Helm chart (or upgrade it when it is
  already installed).

SIMPLE EXPLANATION
  PostgreSQL is the filing cabinet of the ID office. Pods come and go, so
  the cabinet's drawers are not kept in the pod: they live on a
  PersistentVolume, a disk that survives restarts.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-postgresql.sh [OPTIONS]
  Windows       install-postgresql.bat [OPTIONS]
  PowerShell    .\install-postgresql.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --storage-class VALUE StorageClass for the data volume (default: the
                        cluster's default class)
  --storage-size VALUE  Size of the data volume (default: the chart's value)
  --namespace VALUE     Namespace of the component (default: profile value
                        POSTGRES_NAMESPACE)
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
    ./install-postgresql.sh --dry-run
    ./install-postgresql.sh
    ./install-postgresql.sh --profile aks --storage-class managed-csi --storage-size 8Gi
  Windows
    install-postgresql.bat --dry-run
    install-postgresql.bat
    install-postgresql.bat --profile aks --storage-class managed-csi --storage-size 8Gi

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl create namespace <ns> --dry-run=client -o yaml | kubectl apply -f -
  kubectl get secret postgresql-auth -o name
  kubectl get namespace <ns> -o go-template=<fields>
  helm upgrade --install <pinned postgresql chart from config/versions.yaml> --wait [--values=<pv>]
  [--set=persistence.storageClass=<storage-class>] [--set=persistence.size=<storage-size>]

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The data lives on a PersistentVolume. Removing the Helm release keeps the
  PersistentVolumeClaim; the data is only deleted when you delete the claim
  on purpose.
  The chart creates the database and user for Keycloak on the FIRST start
  (empty data folder) from the Secret postgresql-auth.
  On AKS the data volume is an Azure managed disk, which is charged while it
  exists.
  Not installed into the mesh on purpose; limit access with
  networkPolicy.enabled=true (only the Keycloak namespace may connect).

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get, create, patch namespace
  get, list secret
  get, list namespace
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
  create-postgresql-secret, check-postgresql-readiness,
  get-postgresql-status, install-keycloak, uninstall-postgresql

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
  docs/19-Keycloak-Installation.md
  https://www.postgresql.org/docs/18/index.html
  https://hub.docker.com/_/postgres
  https://www.keycloak.org/server/db
============================================================
TK_HELP_EOF

tk_begin
tk_arg storage-class value '' 'k8sname' 0 'StorageClass for the data volume (default: the cluster'\''s default class)'
tk_arg storage-size value '' 'quantity' 0 'Size of the data volume (default: the chart'\''s value)'
tk_arg namespace value '@CFG:POSTGRES_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value POSTGRES_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg values multi '' 'file' 0 'Helm values file (repeatable)'
tk_arg chart-version value '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  local a
  tk_censure "Namespace $(tk_value 'NS')" namespace "$(tk_value 'NS')"
  if ! tk_ok kn get secret postgresql-auth -o name; then
    if [ -z "${OPT_DRY_RUN}" ]; then
      tk_fail 6 "Secret postgresql-auth is missing in namespace $(tk_value 'NS'). Run create-postgresql-secret first: the passwords come from there."
    fi
    tk_warn 'Secret postgresql-auth does not exist yet; a real installation would stop here (create-postgresql-secret).'
  fi
  OPT_INJ="$(tk_get_try ctpl '{{if eq (index .metadata.labels "istio-injection") "enabled"}}enabled{{end}}{{with index .metadata.labels "istio.io/rev"}}{{.}}{{end}}' namespace "$(tk_value 'NS')")"
  if [ -n "${OPT_INJ}" ]; then
    tk_warn "Namespace $(tk_value 'NS') is labelled for sidecar injection. The chart opts the PostgreSQL pod out (sidecar.istio.io/inject=false): a database should not sit behind a sidecar."
  fi
  OPT_PV="$(tk_value 'ROOT')/helm/postgresql/values-$(tk_value 'CFG.PLATFORM').yaml"
  if ! tk_ok fn tk_path_exists "${OPT_PV}"; then
    OPT_PV=''
  fi
  a=(postgresql)
  [ -n "${OPT_PV}" ] && a+=("--values=${OPT_PV}")
  [ -n "${OPT_STORAGE_CLASS}" ] && a+=("--set=persistence.storageClass=${OPT_STORAGE_CLASS}")
  [ -n "${OPT_STORAGE_SIZE}" ] && a+=("--set=persistence.size=${OPT_STORAGE_SIZE}")
  tk_helm_component "${a[@]}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note 'Next: check-postgresql-readiness, then install-keycloak.'
  fi
}

tk_run main
