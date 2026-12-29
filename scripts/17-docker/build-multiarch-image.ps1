# =============================================================================
# build-multiarch-image.ps1 - Build one image for several CPU architectures with Docker Buildx and push it or save it as an archive.
#
# Category  : 17-docker (Docker)
# Operation : local (no cluster change)
# Help      : .\build-multiarch-image.ps1 --help   (or build-multiarch-image.bat /?)
#
# Generated from registry/17-docker.yaml by tools/generate.py.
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
  build-multiarch-image  (version 1.0.0, category 17-docker)

PURPOSE
  Build one image for several CPU architectures with Docker Buildx and push
  it or save it as an archive.

SIMPLE EXPLANATION
  Computers come with different kinds of processors, a bit like countries
  with different power sockets. An image built for one kind does not run on
  the other. A multi-architecture image is a travel adapter: one name,
  several builds inside, and each node picks the one that fits.

WHEN TO USE
  - The source code changed.

USAGE
  Linux/macOS   ./build-multiarch-image.sh --image VALUE --tag VALUE [OPTIONS]
  Windows       build-multiarch-image.bat --image VALUE --tag VALUE [OPTIONS]
  PowerShell    .\build-multiarch-image.ps1 --image VALUE --tag VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --image VALUE         Container image, without the tag
  --tag VALUE           Container image tag (never 'latest' for real
                        deployments)

OPTIONAL ARGUMENTS
  --context VALUE       Build context folder [default: .]
  --dockerfile VALUE    Dockerfile to use
  --platforms VALUE     Comma-separated target platforms [default:
                        linux/amd64,linux/arm64]
  --build-arg VALUE     Build argument, KEY=VALUE (repeatable; never for
                        secrets)
  --push                Push the result to the registry named in --image
  --archive VALUE       Write an OCI archive file instead of pushing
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
    ./build-multiarch-image.sh --image myregistry.azurecr.io/java-api-server --tag 1.0.0 --context ./applications/java-api-server --push
    ./build-multiarch-image.sh --image java-api-server --tag 1.0.0 --context ./applications/java-api-server --archive ./output/java-api-server-1.0.0.oci.tar --dry-run
  Windows
    build-multiarch-image.bat --image myregistry.azurecr.io/java-api-server --tag 1.0.0 --context .\applications/java-api-server --push
    build-multiarch-image.bat --image java-api-server --tag 1.0.0 --context .\applications/java-api-server --archive .\output/java-api-server-1.0.0.oci.tar --dry-run

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  docker buildx version
  docker buildx build --platform=<platforms> --tag=<image>:<tag> [--file=<dockerfile>]
  [--build-arg=<_>] --push <context>
  docker buildx build --platform=<platforms> --tag=<image>:<tag> [--file=<dockerfile>]
  [--build-arg=<_>] --output=type=oci,dest=<archive> <context>

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Use a fixed tag (or a digest). The tag 'latest' is refused or warned
  about: it does not tell you what you are running and breaks rollbacks.
  Sign in to a private registry first: 'docker login REGISTRY' (it prompts
  for the password), or for Azure Container Registry 'az acr login --name
  NAME'. Never pass a password on the command line.
  Building for a foreign architecture uses emulation and is slower. Docker
  Desktop includes the emulators; on Linux install QEMU binfmt handlers.
  If Buildx complains about the 'docker' driver, create a builder once:
  docker buildx create --use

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
  build-docker-image, push-docker-image, get-image-digest,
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
  docs/07-Kind-Guide.md
  https://docs.docker.com/reference/cli/docker/
  https://docs.docker.com/build/building/multi-platform/
  https://docs.docker.com/build/building/best-practices/
============================================================
'@
Initialize-Tk @{ Name = 'build-multiarch-image'; Purpose = 'Build one image for several CPU architectures with Docker Buildx and push it or save it as an archive.'; Deps = 'docker' } $TkHelp
Add-TkArg 'image' 'value' '' 'image' 1 'Container image, without the tag'
Add-TkArg 'tag' 'value' '' 'name' 1 'Container image tag (never ''latest'' for real deployments)'
Add-TkArg 'context' 'value' '.' 'dir' 0 'Build context folder'
Add-TkArg 'dockerfile' 'value' '' 'file' 0 'Dockerfile to use'
Add-TkArg 'platforms' 'value' 'linux/amd64,linux/arm64' 'str' 0 'Comma-separated target platforms'
Add-TkArg 'build-arg' 'multi' '' 'kv' 0 'Build argument, KEY=VALUE (repeatable; never for secrets)'
Add-TkArg 'push' 'flag' '' '' 0 'Push the result to the registry named in --image'
Add-TkArg 'archive' 'value' '' 'path' 0 'Write an OCI archive file instead of pushing'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ("$($Opt['tag'])" -ceq 'latest') {
        Invoke-TkFail @('2', 'The tag ''latest'' is not a version. Give a fixed tag such as 1.0.0.')
    }
    if ((-not $Opt['push']) -and (-not $Opt['archive'])) {
        Invoke-TkFail @('2', 'A multi-architecture image cannot stay in the local image list. Give --push (to a registry) or --archive FILE.')
    }
    Invoke-TkConflict @('push', 'archive')
    if (-not (Test-TkOk @('x', 'docker', 'buildx', 'version'))) {
        Invoke-TkFail @('3', 'Docker Buildx is not installed. It ships with Docker Desktop; on Linux install the docker-buildx plugin.')
    }
    if ($Opt['push']) {
        $a = @('docker', 'buildx', 'build', "--platform=$($Opt['platforms'])", "--tag=$($Opt['image']):$($Opt['tag'])")
        if ($Opt['dockerfile']) { $a += "--file=$($Opt['dockerfile'])" }
        foreach ($i in (Get-TkItems $Opt['build-arg'])) { $a += "--build-arg=$($i)" }
        $a += '--push'
        $a += "$($Opt['context'])"
        Invoke-TkExec $a
    } else {
        $a = @('docker', 'buildx', 'build', "--platform=$($Opt['platforms'])", "--tag=$($Opt['image']):$($Opt['tag'])")
        if ($Opt['dockerfile']) { $a += "--file=$($Opt['dockerfile'])" }
        foreach ($i in (Get-TkItems $Opt['build-arg'])) { $a += "--build-arg=$($i)" }
        $a += "--output=type=oci,dest=$($Opt['archive'])"
        $a += "$($Opt['context'])"
        Invoke-TkExec $a
    }
}

Start-Tk { Invoke-Main }
