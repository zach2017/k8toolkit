# =============================================================================
# test-java-project.ps1 - Run the automated tests (JUnit) of one application.
#
# Category  : 29-java-build (Java Build)
# Operation : local (no cluster change)
# Help      : .\test-java-project.ps1 --help   (or test-java-project.bat /?)
#
# Generated from registry/29-java-build.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib\powershell) and run tools/generate.py again.
# =============================================================================
$ErrorActionPreference = 'Stop'
. ([IO.Path]::Combine($PSScriptRoot, '..', '..', 'lib', 'powershell', 'Tk.ps1'))

$TkHelp = @'
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  test-java-project  (version 1.0.0, category 29-java-build)

PURPOSE
  Run the automated tests (JUnit) of one application.

SIMPLE EXPLANATION
  Before a new recipe goes on the menu the cook tastes it. The tests are
  that tasting: they sign in fake users with different roles and check that
  every door opens or stays shut as intended. They need no Keycloak, no API
  and no cluster.

WHEN TO USE
  - After configuration changes.
  - To prove both the allowed and the rejected case.

USAGE
  Linux/macOS   ./test-java-project.sh --name VALUE [OPTIONS]
  Windows       test-java-project.bat --name VALUE [OPTIONS]
  PowerShell    .\test-java-project.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Application (a folder in applications/)

OPTIONAL ARGUMENTS
  --test VALUE          Run only this test class or method, for example
                        ApiSecurityTests or ApiSecurityTests#helloIsPublic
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
    ./test-java-project.sh --name java-api-server
    ./test-java-project.sh --name java-api-server --test TokenValidationTests
    ./test-java-project.sh --name java-web-client --dry-run
  Windows
    test-java-project.bat --name java-api-server
    test-java-project.bat --name java-api-server --test TokenValidationTests
    test-java-project.bat --name java-web-client --dry-run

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
  The tests need no Keycloak, no cluster and no network (after the first
  download of the libraries).
  A failing test stops the script with exit code 1; the name of the test is
  in the Maven output.
  INTERNAL_MAVEN_REPO_URL (configuration) sends all downloads to an internal
  repository.

REQUIRED DEPENDENCIES
  java

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): java not found on PATH.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  build-java-application, compile-java-project, generate-test-report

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
'@
Initialize-Tk @{ Name = 'test-java-project'; Purpose = 'Run the automated tests (JUnit) of one application.'; Deps = 'java' } $TkHelp
Add-TkArg 'name' 'value' '' 'enum:java-home,java-web-client,java-api-server,java-service-client,java-admin,java-mtls-server,java-mtls-client' 1 'Application (a folder in applications/)'
Add-TkArg 'test' 'value' '' 'str' 0 'Run only this test class or method, for example ApiSecurityTests or ApiSecurityTests#helloIsPublic'
Add-TkArg 'use-system-maven' 'flag' '' '' 0 'Use the installed Maven (mvn) instead of the bundled Maven Wrapper'
Add-TkArg 'maven-settings' 'value' '' 'file' 0 'Your own Maven settings file (for a repository that needs a password)'
Add-TkArg 'offline' 'flag' '' '' 0 'Do not download anything (everything must be in the local Maven repository already)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkNeedJdk @()
    $a = @("$($Opt['name'])", 'test')
    if ($Opt['test']) { $a += "-Dtest=$($Opt['test'])" }
    Invoke-TkMaven $a
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("All tests passed. Reports: applications/$($Opt['name'])/target/surefire-reports.")
    }
}

Start-Tk { Invoke-Main }
