# =============================================================================
# get-image-digest.ps1 - Show the sha256 digest of an image, from the local copy or directly from the registry.
#
# Category  : 17-docker (Docker)
# Operation : local (no cluster change)
# Help      : .\get-image-digest.ps1 --help   (or get-image-digest.bat /?)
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
  get-image-digest  (version 1.0.0, category 17-docker)

PURPOSE
  Show the sha256 digest of an image, from the local copy or directly from
  the registry.

SIMPLE EXPLANATION
  A tag is a sticky label that can be moved to another box. A digest is the
  fingerprint of the box itself. Deploying by digest (image@sha256:...)
  guarantees that every node runs exactly the same bytes, today and next
  year.

WHEN TO USE
  - You want to see the current container images.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-image-digest.sh --image VALUE [OPTIONS]
  Windows       get-image-digest.bat --image VALUE [OPTIONS]
  PowerShell    .\get-image-digest.ps1 --image VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --image VALUE         Image reference, as NAME:TAG

OPTIONAL ARGUMENTS
  --remote              Ask the registry instead of the local image list
                        (needs Docker Buildx)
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
    ./get-image-digest.sh --image myregistry.azurecr.io/java-api-server:1.0.0 --remote
    ./get-image-digest.sh --image curlimages/curl:8.24.0
  Windows
    get-image-digest.bat --image myregistry.azurecr.io/java-api-server:1.0.0 --remote
    get-image-digest.bat --image curlimages/curl:8.24.0

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  docker buildx imagetools inspect <image> --format {{.Manifest.Digest}}
  docker image inspect <image> --format {{range .RepoDigests}}{{println .}}{{end}}

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Use the digest in Helm values (image.digest) when you need an unchangeable
  reference.
  Sign in to a private registry first: 'docker login REGISTRY' (it prompts
  for the password), or for Azure Container Registry 'az acr login --name
  NAME'. Never pass a password on the command line.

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

RELATED SCRIPTS
  inspect-docker-image, push-docker-image, get-pod-images,
  get-deployment-images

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
Initialize-Tk @{ Name = 'get-image-digest'; Purpose = 'Show the sha256 digest of an image, from the local copy or directly from the registry.'; Deps = 'docker' } $TkHelp
Add-TkArg 'image' 'value' '' 'image' 1 'Image reference, as NAME:TAG'
Add-TkArg 'remote' 'flag' '' '' 0 'Ask the registry instead of the local image list (needs Docker Buildx)'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ($Opt['remote']) {
        Invoke-TkPrint @('x', 'docker', 'buildx', 'imagetools', 'inspect', "$($Opt['image'])", '--format', '{{.Manifest.Digest}}')
    } else {
        Invoke-TkPrint @('x', 'docker', 'image', 'inspect', "$($Opt['image'])", '--format', '{{range .RepoDigests}}{{println .}}{{end}}')
        Invoke-TkNote @('No line above means the image was built locally and never pushed or pulled: a digest is assigned by the registry. Use --remote after pushing.')
    }
}

Start-Tk { Invoke-Main }
