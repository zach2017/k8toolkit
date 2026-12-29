#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# run-all-tests.sh - Run the test suites in order - always the ones without a cluster, and with --with-cluster also the ones for an installed demonstration.
#
# Category  : 42-testing (Testing and Script Catalog)
# Operation : read-only
# Help      : ./run-all-tests.sh --help
#
# Generated from registry/42-testing.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='run-all-tests'
TK_PURPOSE='Run the test suites in order - always the ones without a cluster, and with --with-cluster also the ones for an installed demonstration.'
TK_DEPS=''
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  run-all-tests  (version 1.0.0, category 42-testing)

PURPOSE
  Run the test suites in order - always the ones without a cluster, and with
  --with-cluster also the ones for an installed demonstration.

SIMPLE EXPLANATION
  The end-of-year exams: every subject has its own paper, and the report
  card lists each subject with its mark. A subject whose exam could not be
  held shows 'not held' - it is not quietly given a pass.

WHEN TO USE
  - You want the whole flow, not a single task.

USAGE
  Linux/macOS   ./run-all-tests.sh [OPTIONS]
  Windows       run-all-tests.bat [OPTIONS]
  PowerShell    .\run-all-tests.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --with-java           Also run the Java application tests (needs a JDK 25
                        and a Maven repository)
  --with-cluster        Also test the demonstration installed in the cluster
                        of the current context
  --with-mtls           With --with-cluster: also the mutual TLS tests
  --with-keda           With --with-cluster: also the KEDA tests
  --category VALUE      Only this category: the folder (07-pods), its number
                        (07) or its name (pods)
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --fail-on-warning     Return exit code 20 when warnings are found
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
    ./run-all-tests.sh --category 07-pods
    ./run-all-tests.sh --with-java
    ./run-all-tests.sh --with-cluster --namespace demo --with-mtls --with-keda
  Windows
    run-all-tests.bat --category 07-pods
    run-all-tests.bat --with-java
    run-all-tests.bat --with-cluster --namespace demo --with-mtls --with-keda

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  test: run-unit-tests
  test: run-helm-tests
  test: run-cross-platform-tests [--category=<category>]
  test: run-java-tests
  test: run-integration-tests --namespace <ns>
  test: run-security-tests --namespace <ns>
  test: run-sso-tests --namespace <ns>
  test: run-mtls-tests --namespace <ns>
  test: run-keda-tests --namespace <ns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Results are written to output/test-results/SUITE.tsv; the complete output
  of every test is in output/test-results/SUITE/. generate-test-report
  prints them.
  Exit code 0: everything passed. 15: at least one test failed. 19: nothing
  failed, but some tests could not be carried out here (NOT RUN).
  Each line is one suite; the numbers behind it are that suite's own totals.
  Its tests are listed in output/test-results/SUITE.tsv.
  Use a test cluster (Kind, Docker Desktop, a dedicated cluster). The script
  prints the target context first.
  Without --category the cross-platform suite starts about 1000 scripts
  twice and takes several minutes.

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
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
  run-unit-tests, run-helm-tests, run-cross-platform-tests, run-java-tests,
  run-integration-tests, generate-test-report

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
  docs/37-Testing-Guide.md
  https://www.shellcheck.net/wiki/Home
  https://bats-core.readthedocs.io/en/stable/
  https://pester.dev/docs/quick-start
  https://helm.sh/docs/helm/helm_lint/
============================================================
TK_HELP_EOF

tk_begin
tk_arg with-java flag '' '' 0 'Also run the Java application tests (needs a JDK 25 and a Maven repository)'
tk_arg with-cluster flag '' '' 0 'Also test the demonstration installed in the cluster of the current context'
tk_arg with-mtls flag '' '' 0 'With --with-cluster: also the mutual TLS tests'
tk_arg with-keda flag '' '' 0 'With --with-cluster: also the KEDA tests'
tk_arg category value '' 'str' 0 'Only this category: the folder (07-pods), its number (07) or its name (pods)'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  local a
  tk_suite_begin all 'All test suites'
  tk_suite_test 'Unit tests' run-unit-tests
  tk_suite_test 'Helm chart tests' run-helm-tests
  a=('Cross-platform tests' run-cross-platform-tests)
  [ -n "${OPT_CATEGORY}" ] && a+=("--category=${OPT_CATEGORY}")
  tk_suite_test "${a[@]}"
  if [ -n "${OPT_WITH_JAVA}" ]; then
    tk_suite_test 'Java application tests' run-java-tests
  fi
  if [ -n "${OPT_WITH_CLUSTER}" ]; then
    tk_note "Target context: $(tk_value 'CTX')   Namespace: $(tk_value 'NS')"
    tk_suite_test 'Integration tests' run-integration-tests --namespace "$(tk_value 'NS')"
    tk_suite_test 'Security tests' run-security-tests --namespace "$(tk_value 'NS')"
    tk_suite_test 'Single sign-on tests' run-sso-tests --namespace "$(tk_value 'NS')"
    if [ -n "${OPT_WITH_MTLS}" ]; then
      tk_suite_test 'Mutual TLS tests' run-mtls-tests --namespace "$(tk_value 'NS')"
    fi
    if [ -n "${OPT_WITH_KEDA}" ]; then
      tk_suite_test 'KEDA autoscaling tests' run-keda-tests --namespace "$(tk_value 'NS')"
    fi
  fi
  tk_suite_end
}

tk_run main
