# =============================================================================
# build-java-docker-image.ps1 - Build the container image of one application (multi-stage Dockerfile, non-root runtime user).
#
# Category  : 29-java-build (Java Build)
# Operation : local (no cluster change)
# Help      : .\build-java-docker-image.ps1 --help   (or build-java-docker-image.bat /?)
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
  build-java-docker-image  (version 1.0.0, category 29-java-build)

PURPOSE
  Build the container image of one application (multi-stage Dockerfile,
  non-root runtime user).

SIMPLE EXPLANATION
  The image is the sealed shipping box with the meal inside. A multi-stage
  build is a kitchen with two rooms: the first room has all the knives and
  pots (JDK, Maven) and cooks; only the finished meal is carried into the
  second, clean room (a small Java runtime). The knives never leave the
  kitchen, so the box is smaller and safer.

WHEN TO USE
  - The source code changed.

USAGE
  Linux/macOS   ./build-java-docker-image.sh --name VALUE --tag VALUE [OPTIONS]
  Windows       build-java-docker-image.bat --name VALUE --tag VALUE [OPTIONS]
  PowerShell    .\build-java-docker-image.ps1 --name VALUE --tag VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Application (a folder in applications/)
  --tag VALUE           Container image tag (never 'latest' for real
                        deployments)

OPTIONAL ARGUMENTS
  --image VALUE         Image repository (default: REGISTRY_HOST/NAME from
                        the configuration, or just NAME)
  --build-mode VALUE    docker: compile inside the Docker build. host: use
                        the jar already built on this computer [default:
                        docker]
  --target-platform VALUE
                        Target platform, for example linux/amd64
  --build-image VALUE   JDK image for the build stage (default: the pinned
                        image in the Dockerfile)
  --runtime-image VALUE JRE image for the final stage (default: the pinned
                        image in the Dockerfile)
  --maven-settings VALUE
                        Your own Maven settings file, handed to the build as
                        a secret (docker mode)
  --no-cache            Rebuild every layer
  --pull                Always fetch newer base images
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
    ./build-java-docker-image.sh --name java-api-server --tag 1.0.0
    ./build-java-docker-image.sh --name java-api-server --tag 1.0.0 --build-mode host
    ./build-java-docker-image.sh --name java-api-server --tag 1.0.0 --image myregistry.azurecr.io/java-api-server --target-platform linux/amd64
    ./build-java-docker-image.sh --name java-api-server --tag 1.0.0 --dry-run
  Windows
    build-java-docker-image.bat --name java-api-server --tag 1.0.0
    build-java-docker-image.bat --name java-api-server --tag 1.0.0 --build-mode host
    build-java-docker-image.bat --name java-api-server --tag 1.0.0 --image myregistry.azurecr.io/java-api-server --target-platform linux/amd64
    build-java-docker-image.bat --name java-api-server --tag 1.0.0 --dry-run

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  docker build --tag=<repo>:<tag> --file=<dir>/Dockerfile.prebuilt
  [--build-arg=RUNTIME_IMAGE=<runtime-image>] [--platform=<target-platform>] [--no-cache] [--pull]
  <dir>
  docker build --tag=<repo>:<tag> --file=<dir>/Dockerfile [--build-arg=BUILD_IMAGE=<build-image>]
  [--build-arg=RUNTIME_IMAGE=<runtime-image>]
  [--build-arg=MAVEN_MIRROR_URL=<internal_maven_repo_url>]
  [--secret=id=maven_settings,src=<maven-settings>] [--platform=<target-platform>] [--no-cache]
  [--pull] <dir>

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  docker mode needs only Docker. host mode needs
  applications/NAME/target/NAME.jar (build-java-application).
  The image runs as the unprivileged user 10001; the Helm chart adds a
  read-only file system.
  Base images are pinned in the Dockerfile. Air-gapped: point --build-image
  and --runtime-image at your internal registry and set
  INTERNAL_MAVEN_REPO_URL.
  A Maven settings file with a password is passed as a BuildKit secret; it
  is not stored in any image layer. Never pass passwords as build arguments.
  On an ARM computer (Apple Silicon) the image is built for ARM. A cluster
  with x86 nodes needs --target-platform linux/amd64.
  --dry-run prints the Docker command without running it.

REQUIRED DEPENDENCIES
  docker

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): docker not found on PATH.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  build-java-application, load-java-image-kind, push-java-docker-image,
  build-docker-image, build-multiarch-image, inspect-docker-image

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
Initialize-Tk @{ Name = 'build-java-docker-image'; Purpose = 'Build the container image of one application (multi-stage Dockerfile, non-root runtime user).'; Deps = 'docker' } $TkHelp
Add-TkArg 'name' 'value' '' 'enum:java-home,java-web-client,java-api-server,java-service-client,java-admin,java-mtls-server,java-mtls-client' 1 'Application (a folder in applications/)'
Add-TkArg 'tag' 'value' '' 'name' 1 'Container image tag (never ''latest'' for real deployments)'
Add-TkArg 'image' 'value' '' 'str' 0 'Image repository (default: REGISTRY_HOST/NAME from the configuration, or just NAME)'
Add-TkArg 'build-mode' 'value' 'docker' 'enum:docker,host' 0 'docker: compile inside the Docker build. host: use the jar already built on this computer'
Add-TkArg 'target-platform' 'value' '' 'str' 0 'Target platform, for example linux/amd64'
Add-TkArg 'build-image' 'value' '' 'str' 0 'JDK image for the build stage (default: the pinned image in the Dockerfile)'
Add-TkArg 'runtime-image' 'value' '' 'str' 0 'JRE image for the final stage (default: the pinned image in the Dockerfile)'
Add-TkArg 'maven-settings' 'value' '' 'file' 0 'Your own Maven settings file, handed to the build as a secret (docker mode)'
Add-TkArg 'no-cache' 'flag' '' '' 0 'Rebuild every layer'
Add-TkArg 'pull' 'flag' '' '' 0 'Always fetch newer base images'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ("$($Opt['tag'])" -ceq 'latest') {
        Invoke-TkFail @('2', 'The tag ''latest'' is not a version. Give a fixed tag such as 1.0.0 (or a Git commit id).')
    }
    $Opt['dir'] = Get-TkValue @('fn', 'tk_java_app_dir', "$($Opt['name'])")
    $Opt['repo'] = Get-TkValue @('fn', 'tk_java_image', "$($Opt['name'])", "$($Opt['image'])")
    if ("$($Opt['build-mode'])" -ceq 'host') {
        if (-not $Opt['dry-run']) {
            $Opt['jar'] = Get-TkValue @('fn', 'tk_java_jar', "$($Opt['name'])")
        }
        $a = @('docker', 'build', "--tag=$($Opt['repo']):$($Opt['tag'])", "--file=$($Opt['dir'])/Dockerfile.prebuilt")
        if ($Opt['runtime-image']) { $a += "--build-arg=RUNTIME_IMAGE=$($Opt['runtime-image'])" }
        if ($Opt['target-platform']) { $a += "--platform=$($Opt['target-platform'])" }
        if ($Opt['no-cache']) { $a += '--no-cache' }
        if ($Opt['pull']) { $a += '--pull' }
        $a += "$($Opt['dir'])"
        Invoke-TkExec $a
    } else {
        if ($Opt['maven-settings']) {
            if (-not (Test-TkOk @('fn', 'tk_path_exists', "$($Opt['maven-settings'])"))) {
                Invoke-TkFail @('6', "Maven settings file not found: $($Opt['maven-settings'])")
            }
        }
        $a = @('docker', 'build', "--tag=$($Opt['repo']):$($Opt['tag'])", "--file=$($Opt['dir'])/Dockerfile")
        if ($Opt['build-image']) { $a += "--build-arg=BUILD_IMAGE=$($Opt['build-image'])" }
        if ($Opt['runtime-image']) { $a += "--build-arg=RUNTIME_IMAGE=$($Opt['runtime-image'])" }
        if ($true) { $a += "--build-arg=MAVEN_MIRROR_URL=$(Get-TkVal 'CFG.INTERNAL_MAVEN_REPO_URL')" }
        if ($Opt['maven-settings']) { $a += "--secret=id=maven_settings,src=$($Opt['maven-settings'])" }
        if ($Opt['target-platform']) { $a += "--platform=$($Opt['target-platform'])" }
        if ($Opt['no-cache']) { $a += '--no-cache' }
        if ($Opt['pull']) { $a += '--pull' }
        $a += "$($Opt['dir'])"
        Invoke-TkExec $a
    }
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Built $($Opt['repo']):$($Opt['tag']). Next: load-java-image-kind (Kind) or push-java-docker-image (registry), then deploy-$($Opt['name']) --tag $($Opt['tag']).")
    }
}

Start-Tk { Invoke-Main }
