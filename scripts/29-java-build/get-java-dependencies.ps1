# =============================================================================
# get-java-dependencies.ps1 - List the libraries one application uses (the Maven dependency tree).
#
# Category  : 29-java-build (Java Build)
# Operation : local (no cluster change)
# Help      : .\get-java-dependencies.ps1 --help   (or get-java-dependencies.bat /?)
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
  get-java-dependencies  (version 1.0.0, category 29-java-build)

PURPOSE
  List the libraries one application uses (the Maven dependency tree).

SIMPLE EXPLANATION
  The Java applications are like the store's own software for the tills and
  the stock list: small programs that each do one job. This script reads the
  current Java applications and shows them, so you can see what exists and
  how it is doing.

WHEN TO USE
  - You want to see the current Java applications.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-java-dependencies.sh --name VALUE [OPTIONS]
  Windows       get-java-dependencies.bat --name VALUE [OPTIONS]
  PowerShell    .\get-java-dependencies.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Application (a folder in applications/)

OPTIONAL ARGUMENTS
  --scope VALUE         Only libraries of this scope
  --use-system-maven    Use the installed Maven (mvn) instead of the bundled
                        Maven Wrapper
  --maven-settings VALUE
                        Your own Maven settings file (for a repository that
                        needs a password)
  --offline             Do not download anything (everything must be in the
                        local Maven repository already)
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
    ./get-java-dependencies.sh --name java-api-server
    ./get-java-dependencies.sh --name java-api-server --scope runtime
  Windows
    get-java-dependencies.bat --name java-api-server
    get-java-dependencies.bat --name java-api-server --scope runtime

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
  Useful for an air-gapped network: these are the libraries the internal
  Maven repository must offer.
  Versions come from the Spring Boot parent in pom.xml; they are not chosen
  one by one.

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
  list-required-tools, build-java-application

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
Initialize-Tk @{ Name = 'get-java-dependencies'; Purpose = 'List the libraries one application uses (the Maven dependency tree).'; Deps = '' } $TkHelp
Add-TkArg 'name' 'value' '' 'enum:java-home,java-web-client,java-api-server,java-service-client,java-admin,java-mtls-server,java-mtls-client' 1 'Application (a folder in applications/)'
Add-TkArg 'scope' 'value' '' 'enum:compile,runtime,test' 0 'Only libraries of this scope'
Add-TkArg 'use-system-maven' 'flag' '' '' 0 'Use the installed Maven (mvn) instead of the bundled Maven Wrapper'
Add-TkArg 'maven-settings' 'value' '' 'file' 0 'Your own Maven settings file (for a repository that needs a password)'
Add-TkArg 'offline' 'flag' '' '' 0 'Do not download anything (everything must be in the local Maven repository already)'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $a = @("$($Opt['name'])", 'dependency:tree')
    if ($Opt['scope']) { $a += "-Dscope=$($Opt['scope'])" }
    Invoke-TkMaven $a
}

Start-Tk { Invoke-Main }
