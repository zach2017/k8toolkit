# =============================================================================
# run-java-application.ps1 - Start one application on this computer from its built jar (stop it with Ctrl+C).
#
# Category  : 29-java-build (Java Build)
# Operation : local (no cluster change)
# Help      : .\run-java-application.ps1 --help   (or run-java-application.bat /?)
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
  run-java-application  (version 1.0.0, category 29-java-build)

PURPOSE
  Start one application on this computer from its built jar (stop it with
  Ctrl+C).

SIMPLE EXPLANATION
  The Java applications are like the store's own software for the tills and
  the stock list: small programs that each do one job. This script runs a
  sequence of steps.

WHEN TO USE
  - You want the whole flow, not a single task.

USAGE
  Linux/macOS   ./run-java-application.sh --name VALUE [OPTIONS]
  Windows       run-java-application.bat --name VALUE [OPTIONS]
  PowerShell    .\run-java-application.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Application (a folder in applications/)

OPTIONAL ARGUMENTS
  --spring-profile VALUE
                        Spring profile(s), for example local or local,pkcs12
                        [default: local]
  --client-secret-file VALUE
                        File that holds the Keycloak client secret
                        (java-web-client, java-admin, java-service-client)
  --output VALUE        Output format: text (default: profile value, else
                        text)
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
    ./run-java-application.sh --name java-home
    ./run-java-application.sh --name java-api-server
    ./run-java-application.sh --name java-web-client --client-secret-file ./secrets/java-web-client.secret
  Windows
    run-java-application.bat --name java-home
    run-java-application.bat --name java-api-server
    run-java-application.bat --name java-web-client --client-secret-file .\secrets/java-web-client.secret

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  java -jar <jar> --spring.profiles.active=<spring-profile>

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Build the jar first: build-java-application --name NAME.
  The client secret is read from a FILE by the application; it is never
  typed on the command line. Keep the file outside version control (the
  secrets folder is ignored by Git).
  Other settings are environment variables (APP_OIDC_ISSUER_URI,
  APP_API_BASE_URL ...); see the README of the application.
  The local profile uses its own ports (9080 and up) so that several
  applications can run side by side.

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

RELATED SCRIPTS
  build-java-application, check-java-version, create-keycloak-client-secret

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
Initialize-Tk @{ Name = 'run-java-application'; Purpose = 'Start one application on this computer from its built jar (stop it with Ctrl+C).'; Deps = 'java' } $TkHelp
Add-TkArg 'name' 'value' '' 'enum:java-home,java-web-client,java-api-server,java-service-client,java-admin,java-mtls-server,java-mtls-client' 1 'Application (a folder in applications/)'
Add-TkArg 'spring-profile' 'value' 'local' 'str' 0 'Spring profile(s), for example local or local,pkcs12'
Add-TkArg 'client-secret-file' 'value' '' 'file' 0 'File that holds the Keycloak client secret (java-web-client, java-admin, java-service-client)'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['jar'] = Get-TkValue @('fn', 'tk_java_jar', "$($Opt['name'])")
    if ($Opt['client-secret-file']) {
        if (-not (Test-TkOk @('fn', 'tk_path_exists', "$($Opt['client-secret-file'])"))) {
            Invoke-TkFail @('6', "Secret file not found: $($Opt['client-secret-file'])")
        }
        $env:APP_OIDC_CLIENT_SECRET_FILE = [string]$global:TkOpt['client-secret-file']
    }
    Invoke-TkNote @("Starting $($Opt['name']) with the profile '$($Opt['spring-profile'])'. Ports on this computer are listed in applications/$($Opt['name'])/README.md. Stop with Ctrl+C.")
    Invoke-TkStream @('java', '-jar', "$($Opt['jar'])", "--spring.profiles.active=$($Opt['spring-profile'])")
}

Start-Tk { Invoke-Main } -Direct
