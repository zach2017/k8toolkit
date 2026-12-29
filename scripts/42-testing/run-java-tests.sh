#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# run-java-tests.sh - Run the tests of the Java applications - JUnit, Spring Security, mock JWT, role and certificate tests - with the Maven Wrapper.
#
# Category  : 42-testing (Testing and Script Catalog)
# Operation : local (no cluster change)
# Help      : ./run-java-tests.sh --help
#
# Generated from registry/42-testing.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='run-java-tests'
TK_PURPOSE='Run the tests of the Java applications - JUnit, Spring Security, mock JWT, role and certificate tests - with the Maven Wrapper.'
TK_DEPS=''
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  run-java-tests  (version 1.0.0, category 42-testing)

PURPOSE
  Run the tests of the Java applications - JUnit, Spring Security, mock JWT,
  role and certificate tests - with the Maven Wrapper.

SIMPLE EXPLANATION
  Each classroom takes its own test. A class whose test cannot be held (no
  room, no paper) is written down as 'not held', not as 'passed'.

WHEN TO USE
  - You want the whole flow, not a single task.

USAGE
  Linux/macOS   ./run-java-tests.sh [OPTIONS]
  Windows       run-java-tests.bat [OPTIONS]
  PowerShell    .\run-java-tests.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Only this application
  --fail-on-warning     Return exit code 20 when warnings are found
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
    ./run-java-tests.sh
    ./run-java-tests.sh --name java-api-server
  Windows
    run-java-tests.bat
    run-java-tests.bat --name java-api-server

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  test: test-java-project --name <name>
  test: test-java-project --name java-home
  test: test-java-project --name java-api-server
  test: test-java-project --name java-web-client
  test: test-java-project --name java-admin
  test: test-java-project --name java-service-client
  test: test-java-project --name java-mtls-server
  test: test-java-project --name java-mtls-client

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Results are written to output/test-results/SUITE.tsv; the complete output
  of every test is in output/test-results/SUITE/. generate-test-report
  prints them.
  Exit code 0: everything passed. 15: at least one test failed. 19: nothing
  failed, but some tests could not be carried out here (NOT RUN).
  Needs a JDK 25 and access to a Maven repository (Maven Central, or
  INTERNAL_MAVEN_REPO_URL). Without a JDK 25 the tests are NOT RUN.
  The tests need no cluster and no Keycloak: tokens and certificates are
  made up inside the tests.
  Container start tests need Docker: build-java-docker-image, then
  run-java-application.

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.

RELATED SCRIPTS
  test-java-project, build-java-application, check-java-version,
  run-all-tests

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
tk_arg name value '' 'enum:java-home,java-web-client,java-api-server,java-service-client,java-admin,java-mtls-server,java-mtls-client' 0 'Only this application'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  tk_suite_begin java 'Java application tests'
  if [ -n "${OPT_NAME}" ]; then
    tk_suite_test "${OPT_NAME}" test-java-project --name "${OPT_NAME}"
  else
    tk_suite_test 'java-home (public page, security headers)' test-java-project --name java-home
    tk_suite_test 'java-api-server (JWT validation, issuer, audience, roles)' test-java-project --name java-api-server
    tk_suite_test 'java-web-client (login redirect, session, logout)' test-java-project --name java-web-client
    tk_suite_test 'java-admin (administrator role, security events)' test-java-project --name java-admin
    tk_suite_test 'java-service-client (client credentials, retries)' test-java-project --name java-service-client
    tk_suite_test 'java-mtls-server (client certificate required, allow-list)' test-java-project --name java-mtls-server
    tk_suite_test 'java-mtls-client (trust, host name, missing certificate)' test-java-project --name java-mtls-client
  fi
  tk_suite_end
}

tk_run main
