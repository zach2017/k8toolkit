# =============================================================================
# build-all-java-applications.ps1 - Build all seven demonstration applications, one after the other.
#
# Category  : 29-java-build (Java Build)
# Operation : local (no cluster change)
# Help      : .\build-all-java-applications.ps1 --help   (or build-all-java-applications.bat /?)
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
  build-all-java-applications  (version 1.0.0, category 29-java-build)

PURPOSE
  Build all seven demonstration applications, one after the other.

SIMPLE EXPLANATION
  The Java applications are like the store's own software for the tills and
  the stock list: small programs that each do one job. This script builds
  the Java applications on this computer.

WHEN TO USE
  - The source code changed.

USAGE
  Linux/macOS   ./build-all-java-applications.sh [OPTIONS]
  Windows       build-all-java-applications.bat [OPTIONS]
  PowerShell    .\build-all-java-applications.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --tag VALUE           Image tag, for example 1.0.0. With a tag the
                        container images are built too
  --build-mode VALUE    Where Maven runs: on this computer (needs a JDK 25)
                        or inside Docker [default: host]
  --load-kind           After building each image, load it into the Kind
                        cluster
  --skip-tests          Do not run the tests (host build)
  --use-system-maven    Use the installed Maven (mvn) instead of the bundled
                        Maven Wrapper
  --offline             Do not download anything (everything must be in the
                        local Maven repository already)
  --keep-going          Build the remaining applications when one fails
  --dry-run             Preview the change without applying it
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
    ./build-all-java-applications.sh
    ./build-all-java-applications.sh --tag 1.0.0 --profile kind --load-kind
    ./build-all-java-applications.sh --tag 1.0.0 --build-mode docker --keep-going
  Windows
    build-all-java-applications.bat
    build-all-java-applications.bat --tag 1.0.0 --profile kind --load-kind
    build-all-java-applications.bat --tag 1.0.0 --build-mode docker --keep-going

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  toolkit script: build-java-application --name <_> --build-mode <build-mode> [--tag=<tag>]
  [--load-kind] [--skip-tests] [--use-system-maven] [--offline] [--dry-run]

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Stops at the first failure unless --keep-going is given; then the exit
  code is 19 (partly done) and the failed applications are listed.
  The first build downloads the libraries and takes a few minutes; later
  builds are much faster.

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).
  Optional: java, docker.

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  build-java-application, load-java-image-kind, run-complete-demo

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
Initialize-Tk @{ Name = 'build-all-java-applications'; Purpose = 'Build all seven demonstration applications, one after the other.'; Deps = '' } $TkHelp
Add-TkArg 'tag' 'value' '' 'str' 0 'Image tag, for example 1.0.0. With a tag the container images are built too'
Add-TkArg 'build-mode' 'value' 'host' 'enum:host,docker' 0 'Where Maven runs: on this computer (needs a JDK 25) or inside Docker'
Add-TkArg 'load-kind' 'flag' '' '' 0 'After building each image, load it into the Kind cluster'
Add-TkArg 'skip-tests' 'flag' '' '' 0 'Do not run the tests (host build)'
Add-TkArg 'use-system-maven' 'flag' '' '' 0 'Use the installed Maven (mvn) instead of the bundled Maven Wrapper'
Add-TkArg 'offline' 'flag' '' '' 0 'Do not download anything (everything must be in the local Maven repository already)'
Add-TkArg 'keep-going' 'flag' '' '' 0 'Build the remaining applications when one fails'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['apps'] = Get-TkValue @('fn', 'tk_java_apps')
    $Opt['failed'] = ''
    $Opt['built'] = '0'
    foreach ($i in (Get-TkItems $Opt['apps'])) {
        $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
        Invoke-TkSay @("=== $($i) ===")
        $a = @('build-java-application', '--name', "$($i)", '--build-mode', "$($Opt['build-mode'])")
        if ($Opt['tag']) { $a += "--tag=$($Opt['tag'])" }
        if ($Opt['load-kind']) { $a += '--load-kind' }
        if ($Opt['skip-tests']) { $a += '--skip-tests' }
        if ($Opt['use-system-maven']) { $a += '--use-system-maven' }
        if ($Opt['offline']) { $a += '--offline' }
        if ($Opt['dry-run']) { $a += '--dry-run' }
        Invoke-TkTrycall $a
        if ("$($global:TkS.Rc)" -ceq '0') {
            $global:TkOpt['built'] = [int]$global:TkOpt['built'] + 1
        } else {
            $global:TkOpt['failed'] = ([string]$global:TkOpt['failed'] + ' ' + $i)
            if (-not $Opt['keep-going']) {
                Invoke-TkFail @('1', "Building $($i) failed. Fix it, or add --keep-going to build the others anyway.")
            }
        }
    }
    if ($Opt['failed']) {
        Invoke-TkFail @('19', "Built $($Opt['built']) application(s); failed:$($Opt['failed'])")
    }
    Invoke-TkNote @("Built all $($Opt['built']) applications.")
}

Start-Tk { Invoke-Main }
