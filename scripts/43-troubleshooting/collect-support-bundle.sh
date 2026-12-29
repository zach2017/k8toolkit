#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# collect-support-bundle.sh - Collect the reports that someone helping you will ask for - cluster, namespace, errors, events - into one folder, with secrets masked.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : ./collect-support-bundle.sh --help
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='collect-support-bundle'
TK_PURPOSE='Collect the reports that someone helping you will ask for - cluster, namespace, errors, events - into one folder, with secrets masked.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  collect-support-bundle  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Collect the reports that someone helping you will ask for - cluster,
  namespace, errors, events - into one folder, with secrets masked.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers many pieces of information about the problems into one
  folder.

WHEN TO USE
  - You are asking someone else for help and they need the facts.

USAGE
  Linux/macOS   ./collect-support-bundle.sh [OPTIONS]
  Windows       collect-support-bundle.bat [OPTIONS]
  PowerShell    .\collect-support-bundle.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --output-dir VALUE    Folder in which the bundle folder is created
                        [default: ./output]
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
    ./collect-support-bundle.sh --namespace demo
    ./collect-support-bundle.sh --namespace demo --output-dir /tmp/support
  Windows
    collect-support-bundle.bat --namespace demo
    collect-support-bundle.bat --namespace demo --output-dir /tmp/support

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  mkdir -p <dir>
  toolkit script: get-cluster-info --output text --output-file <dir>/cluster-info.txt
  [--context=<ctx>]
  toolkit script: diagnose-cluster --output text --output-file <dir>/diagnose-cluster.txt
  [--context=<ctx>]
  toolkit script: get-nodes --output text --output-file <dir>/nodes.txt [--context=<ctx>]
  toolkit script: diagnose-namespace --namespace <ns> --output text --output-file
  <dir>/diagnose-namespace.txt [--context=<ctx>]
  toolkit script: get-pods --namespace <ns> --output text --output-file <dir>/pods.txt
  [--context=<ctx>]
  toolkit script: get-deployments --namespace <ns> --output text --output-file <dir>/deployments.txt
  [--context=<ctx>]
  toolkit script: get-services --namespace <ns> --output text --output-file <dir>/services.txt
  [--context=<ctx>]
  toolkit script: get-namespace-events --namespace <ns> --output text --output-file <dir>/events.txt
  [--context=<ctx>]
  toolkit script: get-namespace-errors --namespace <ns> --output text --output-file <dir>/errors.txt
  [--context=<ctx>]
  toolkit script: get-istio-status --output text --output-file <dir>/istio-status.txt
  [--context=<ctx>]
  toolkit script: get-mtls-status --namespace <ns> --output text --output-file <dir>/mtls-status.txt
  [--context=<ctx>]
  toolkit script: get-secrets --namespace <ns> --output text --output-file <dir>/secret-names.txt
  [--context=<ctx>]
  toolkit script: list-helm-releases --all-namespaces --output text --output-file
  <dir>/helm-releases.txt [--context=<ctx>]

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A step that fails (a component that is not installed, a missing
  permission) is skipped; its file then holds the error message, which is
  useful information too.
  Nothing in the cluster is changed.
  Secret NAMES are listed (secret-names.txt), never values.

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
  diagnose-cluster, diagnose-namespace, export-logs,
  generate-full-platform-report, generate-error-report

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
  docs/33-Troubleshooting.md
  https://kubernetes.io/docs/tasks/debug/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/
  https://istio.io/latest/docs/ops/common-problems/
  https://keda.sh/docs/latest/troubleshooting/
============================================================
TK_HELP_EOF

tk_begin
tk_arg output-dir value './output' 'path' 0 'Folder in which the bundle folder is created'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  local a
  OPT_DIR="${OPT_OUTPUT_DIR}/support-bundle-$(tk_value 'NS')-$(tk_value 'STAMP')"
  if tk_ok fn tk_path_exists "${OPT_DIR}"; then
    tk_fail 17 "The folder ${OPT_DIR} already exists."
  fi
  tk_run_cmd mkdir -p "${OPT_DIR}"
  tk_note "Collecting into ${OPT_DIR} (read-only; this can take a minute) ..."
  a=(get-cluster-info --output text --output-file "${OPT_DIR}/cluster-info.txt")
  true && a+=("--context=$(tk_value 'CTX')")
  tk_trycall "${a[@]}"
  a=(diagnose-cluster --output text --output-file "${OPT_DIR}/diagnose-cluster.txt")
  true && a+=("--context=$(tk_value 'CTX')")
  tk_trycall "${a[@]}"
  a=(get-nodes --output text --output-file "${OPT_DIR}/nodes.txt")
  true && a+=("--context=$(tk_value 'CTX')")
  tk_trycall "${a[@]}"
  a=(diagnose-namespace --namespace "$(tk_value 'NS')" --output text --output-file "${OPT_DIR}/diagnose-namespace.txt")
  true && a+=("--context=$(tk_value 'CTX')")
  tk_trycall "${a[@]}"
  a=(get-pods --namespace "$(tk_value 'NS')" --output text --output-file "${OPT_DIR}/pods.txt")
  true && a+=("--context=$(tk_value 'CTX')")
  tk_trycall "${a[@]}"
  a=(get-deployments --namespace "$(tk_value 'NS')" --output text --output-file "${OPT_DIR}/deployments.txt")
  true && a+=("--context=$(tk_value 'CTX')")
  tk_trycall "${a[@]}"
  a=(get-services --namespace "$(tk_value 'NS')" --output text --output-file "${OPT_DIR}/services.txt")
  true && a+=("--context=$(tk_value 'CTX')")
  tk_trycall "${a[@]}"
  a=(get-namespace-events --namespace "$(tk_value 'NS')" --output text --output-file "${OPT_DIR}/events.txt")
  true && a+=("--context=$(tk_value 'CTX')")
  tk_trycall "${a[@]}"
  a=(get-namespace-errors --namespace "$(tk_value 'NS')" --output text --output-file "${OPT_DIR}/errors.txt")
  true && a+=("--context=$(tk_value 'CTX')")
  tk_trycall "${a[@]}"
  a=(get-istio-status --output text --output-file "${OPT_DIR}/istio-status.txt")
  true && a+=("--context=$(tk_value 'CTX')")
  tk_trycall "${a[@]}"
  a=(get-mtls-status --namespace "$(tk_value 'NS')" --output text --output-file "${OPT_DIR}/mtls-status.txt")
  true && a+=("--context=$(tk_value 'CTX')")
  tk_trycall "${a[@]}"
  a=(get-secrets --namespace "$(tk_value 'NS')" --output text --output-file "${OPT_DIR}/secret-names.txt")
  true && a+=("--context=$(tk_value 'CTX')")
  tk_trycall "${a[@]}"
  a=(list-helm-releases --all-namespaces --output text --output-file "${OPT_DIR}/helm-releases.txt")
  true && a+=("--context=$(tk_value 'CTX')")
  tk_trycall "${a[@]}"
  tk_note "Bundle written: ${OPT_DIR}"
  tk_note 'It holds reports only: no Secret values, no raw logs, no kubeconfig. It DOES name your namespaces, workloads, images and hosts - review it before you send it to anyone.'
  tk_note "Add application logs yourself if asked: export-logs --namespace $(tk_value 'NS') (masks passwords and tokens)."
}

tk_run main
