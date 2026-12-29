#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# clean-java-project.sh - Delete the build output (the target folder) of one application.
#
# Category  : 29-java-build (Java Build)
# Operation : local (no cluster change)
# Help      : ./clean-java-project.sh --help
#
# Generated from registry/29-java-build.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='clean-java-project'
TK_PURPOSE='Delete the build output (the target folder) of one application.'
TK_DEPS=''
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  clean-java-project  (version 1.0.0, category 29-java-build)

PURPOSE
  Delete the build output (the target folder) of one application.

SIMPLE EXPLANATION
  The Java applications are like the store's own software for the tills and
  the stock list: small programs that each do one job. This script deletes
  build output on this computer.

WHEN TO USE
  - A build behaves strangely and you want a fresh start.

USAGE
  Linux/macOS   ./clean-java-project.sh --name VALUE [OPTIONS]
  Windows       clean-java-project.bat --name VALUE [OPTIONS]
  PowerShell    .\clean-java-project.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Application (a folder in applications/)

OPTIONAL ARGUMENTS
  --use-system-maven    Use the installed Maven (mvn) instead of the bundled
                        Maven Wrapper
  --maven-settings VALUE
                        Your own Maven settings file (for a repository that
                        needs a password)
  --offline             Do not download anything (everything must be in the
                        local Maven repository already)
  --dry-run             Preview the change without applying it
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
    ./clean-java-project.sh --name java-api-server --dry-run
    ./clean-java-project.sh --name java-api-server
  Windows
    clean-java-project.bat --name java-api-server --dry-run
    clean-java-project.bat --name java-api-server

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Maven runs through the Maven Wrapper in the application folder (mvnw,
  mvnw.cmd on Windows). --use-system-maven uses an installed Maven instead.
  INTERNAL_MAVEN_REPO_URL (configuration) sends all downloads to an internal
  repository. A password for it belongs in your own settings file
  (--maven-settings), never on the command line.
  --dry-run prints the Maven command without running it.

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  build-java-application, package-java-project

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
  docs/23-Java25-Spring-Boot.md
  https://docs.spring.io/spring-boot/index.html
  https://maven.apache.org/wrapper/
  https://docs.docker.com/build/building/multi-stage/
  https://adoptium.net/temurin/releases/?version=25
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value '' 'enum:java-home,java-web-client,java-api-server,java-service-client,java-admin,java-mtls-server,java-mtls-client' 1 'Application (a folder in applications/)'
tk_arg use-system-maven flag '' '' 0 'Use the installed Maven (mvn) instead of the bundled Maven Wrapper'
tk_arg maven-settings value '' 'file' 0 'Your own Maven settings file (for a repository that needs a password)'
tk_arg offline flag '' '' 0 'Do not download anything (everything must be in the local Maven repository already)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  tk_maven "${OPT_NAME}" clean
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "Removed applications/${OPT_NAME}/target."
  fi
}

tk_run main
