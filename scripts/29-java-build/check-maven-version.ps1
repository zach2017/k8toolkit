# =============================================================================
# check-maven-version.ps1 - Check the Maven Wrapper of every application and, if Maven is installed, its version.
#
# Category  : 29-java-build (Java Build)
# Operation : local (no cluster change)
# Help      : .\check-maven-version.ps1 --help   (or check-maven-version.bat /?)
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
  check-maven-version  (version 1.0.0, category 29-java-build)

PURPOSE
  Check the Maven Wrapper of every application and, if Maven is installed,
  its version.

SIMPLE EXPLANATION
  Maven is the kitchen helper that fetches all ingredients (libraries) and
  follows the recipe (pom.xml). The Maven Wrapper is a note on the fridge
  that says exactly which helper to call, so every cook uses the same one.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-maven-version.sh [OPTIONS]
  Windows       check-maven-version.bat [OPTIONS]
  PowerShell    .\check-maven-version.ps1 [OPTIONS]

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
    ./check-maven-version.sh
    ./check-maven-version.sh --output json
  Windows
    check-maven-version.bat
    check-maven-version.bat --output json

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
  The wrapper downloads Maven the first time it runs (into the .m2 folder in
  your home directory). Air-gapped: set INTERNAL_MAVEN_REPO_URL, or install
  Maven and use --use-system-maven.
  To verify the download add distributionSha256Sum to
  .mvn/wrapper/maven-wrapper.properties (see
  applications/_shared/README.md).

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).
  Optional: mvn.

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.

RELATED SCRIPTS
  check-maven, check-java-version, build-java-application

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
Initialize-Tk @{ Name = 'check-maven-version'; Purpose = 'Check the Maven Wrapper of every application and, if Maven is installed, its version.'; Deps = '' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('Maven for the demonstration applications')
    $Opt['apps'] = Get-TkValue @('fn', 'tk_java_apps')
    foreach ($i in (Get-TkItems $Opt['apps'])) {
        $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
        Invoke-TkCheck @("Maven Wrapper of $($i)", 'ok', '', '6', "applications/$($i)/mvnw is missing. Restore it with: python3 tools/sync-applications.py", '', 'fn', 'tk_path_exists', "$(Get-TkVal 'ROOT')/applications/$($i)/mvnw")
    }
    Invoke-TkInfoline @("Maven version the wrapper downloads: $(Get-TkVal 'VER.maven.version')")
    Invoke-TkInfoline @("Maven Wrapper version: $(Get-TkVal 'VER.maven.wrapper')")
    if ((Test-TkOk @('has', 'mvn'))) {
        Invoke-TkShow @('Installed Maven (used only with --use-system-maven)', 'fn', 'tk_tool_version', 'mvn')
        Invoke-TkWcheck @('Installed Maven is new enough', 'ok', '', '3', 'Spring Boot 4 needs Maven 3.6.3 or newer. The bundled Maven Wrapper is not affected.', '', 'fn', 'tk_tool_at_least', 'mvn', "$(Get-TkVal 'VER.maven.minimum')")
    } else {
        Invoke-TkSkip @('Installed Maven', 'not installed, and not needed: the Maven Wrapper is used')
    }
    if ((Test-TkOk @('fn', 'tk_env_value', 'INTERNAL_MAVEN_REPO_URL'))) {
        Invoke-TkShow @('Internal Maven repository (INTERNAL_MAVEN_REPO_URL)', 'fn', 'tk_env_value', 'INTERNAL_MAVEN_REPO_URL')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
