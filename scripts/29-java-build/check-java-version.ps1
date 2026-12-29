# =============================================================================
# check-java-version.ps1 - Check that this computer has the Java version (a JDK 25) the demonstration applications are built with.
#
# Category  : 29-java-build (Java Build)
# Operation : local (no cluster change)
# Help      : .\check-java-version.ps1 --help   (or check-java-version.bat /?)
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
  check-java-version  (version 1.0.0, category 29-java-build)

PURPOSE
  Check that this computer has the Java version (a JDK 25) the demonstration
  applications are built with.

SIMPLE EXPLANATION
  A recipe written for a new oven does not work in an old one. The
  applications are written for Java 25; this script checks that your
  computer has that 'oven'. If it does not, you can still bake in the bakery
  next door: a Docker build brings its own Java.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-java-version.sh [OPTIONS]
  Windows       check-java-version.bat [OPTIONS]
  PowerShell    .\check-java-version.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --fail-on-warning     Return exit code 20 when warnings are found
  --output VALUE        Output format: text, json, yaml, csv, markdown, html
                        (default: profile value, else text)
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
    ./check-java-version.sh
    ./check-java-version.sh --output json
  Windows
    check-java-version.bat
    check-java-version.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Java is only needed to build on this computer (build mode 'host').
  build-java-docker-image builds inside Docker and needs no Java here.
  JAVA_HOME should point to the JDK 25 when several Java versions are
  installed; the Maven Wrapper uses it.

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).
  Optional: java.

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.

RELATED SCRIPTS
  check-java, check-maven-version, build-java-application,
  build-java-docker-image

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
Initialize-Tk @{ Name = 'check-java-version'; Purpose = 'Check that this computer has the Java version (a JDK 25) the demonstration applications are built with.'; Deps = '' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('Java for the demonstration applications')
    Invoke-TkCheck @('Java is installed', 'ok', '', '3', 'No java command was found. Install a JDK 25 (for example Eclipse Temurin), or build inside Docker with build-java-docker-image, which needs no JDK.', 'check-java build-java-docker-image', 'fn', 'tk_tool_version', 'java')
    if ((Test-TkOk @('has', 'java'))) {
        Invoke-TkShow @('Installed version', 'fn', 'tk_tool_version', 'java')
        Invoke-TkShow @('Location', 'fn', 'tk_tool_path', 'java')
        Invoke-TkShow @('JAVA_HOME', 'fn', 'tk_env_value', 'JAVA_HOME')
        Invoke-TkCheck @('Java is version 25 or newer', 'ok', '', '3', 'The applications are compiled for Java 25. An older JDK stops with ''release version 25 not supported''. Install a JDK 25 or build inside Docker.', 'build-java-docker-image', 'fn', 'tk_tool_at_least', 'java', '25')
        Invoke-TkCheck @('A full JDK is installed (javac), not only a runtime', 'ok', '', '3', 'javac was not found: this looks like a Java runtime (JRE). Compiling needs a JDK.', 'build-java-docker-image', 'fn', 'tk_tool_version', 'javac')
    }
    Invoke-TkInfoline @("Java in the container images: $(Get-TkVal 'VER.java.jdk_build')")
    Invoke-TkInfoline @("Spring Boot: $(Get-TkVal 'VER.spring_boot.version')")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
