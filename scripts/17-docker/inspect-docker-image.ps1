# =============================================================================
# inspect-docker-image.ps1 - Show the main facts of a local image (id, digests, architecture, size, user, ports, entrypoint).
#
# Category  : 17-docker (Docker)
# Operation : local (no cluster change)
# Help      : .\inspect-docker-image.ps1 --help   (or inspect-docker-image.bat /?)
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
  inspect-docker-image  (version 1.0.0, category 17-docker)

PURPOSE
  Show the main facts of a local image (id, digests, architecture, size,
  user, ports, entrypoint).

SIMPLE EXPLANATION
  A container image is like a sealed box with a uniform, tools and
  instructions for one job: open it anywhere and the employee can start
  working. This script looks inside one of the container images and shows
  its details.

WHEN TO USE
  - You want to know exactly what you have.

USAGE
  Linux/macOS   ./inspect-docker-image.sh --image VALUE [OPTIONS]
  Windows       inspect-docker-image.bat --image VALUE [OPTIONS]
  PowerShell    .\inspect-docker-image.ps1 --image VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --image VALUE         Image reference, as NAME:TAG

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
    ./inspect-docker-image.sh --image localhost:5001/java-api-server:1.0.0
    ./inspect-docker-image.sh --image curlimages/curl:8.24.0 --output json
  Windows
    inspect-docker-image.bat --image localhost:5001/java-api-server:1.0.0
    inspect-docker-image.bat --image curlimages/curl:8.24.0 --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  docker image inspect <image> --format {{.Id}}
  docker image inspect <image> --format {{range .RepoDigests}}{{println .}}{{end}}
  docker image inspect <image> --format {{.Created}}
  docker image inspect <image> --format {{.Os}}/{{.Architecture}}
  docker image inspect <image> --format {{.Size}}
  docker image inspect <image> --format {{.Config.User}}
  docker image inspect <image> --format {{.Config.Entrypoint}}
  docker image inspect <image> --format {{.Config.Cmd}}
  docker image inspect <image> --format {{range $p, $v := .Config.ExposedPorts}}{{$p}} {{end}}
  docker image inspect <image> --format {{len .RootFS.Layers}}

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  An empty 'User' means the container runs as root unless Kubernetes is told
  otherwise. The toolkit's Dockerfiles set a non-root user.
  Environment variables of the image are not printed, because images
  sometimes carry secrets there (they should not).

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
  get-image-digest, get-docker-images, get-root-containers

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
Initialize-Tk @{ Name = 'inspect-docker-image'; Purpose = 'Show the main facts of a local image (id, digests, architecture, size, user, ports, entrypoint).'; Deps = 'docker' } $TkHelp
Add-TkArg 'image' 'value' '' 'image' 1 'Image reference, as NAME:TAG'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('Image details')
    Invoke-TkField @('Image', "$($Opt['image'])")
    Invoke-TkCheck @('The image exists on this computer', 'ok', '', '6', 'No local image with this name and tag. Build it or pull it first.', 'get-docker-images pull-docker-image build-docker-image', 'x', 'docker', 'image', 'inspect', "$($Opt['image'])", '--format', '{{.Id}}')
    Invoke-TkShow @('Image ID', 'x', 'docker', 'image', 'inspect', "$($Opt['image'])", '--format', '{{.Id}}')
    Invoke-TkShow @('Repository digests', 'x', 'docker', 'image', 'inspect', "$($Opt['image'])", '--format', '{{range .RepoDigests}}{{println .}}{{end}}')
    Invoke-TkShow @('Created', 'x', 'docker', 'image', 'inspect', "$($Opt['image'])", '--format', '{{.Created}}')
    Invoke-TkShow @('Platform', 'x', 'docker', 'image', 'inspect', "$($Opt['image'])", '--format', '{{.Os}}/{{.Architecture}}')
    Invoke-TkShow @('Size (bytes)', 'x', 'docker', 'image', 'inspect', "$($Opt['image'])", '--format', '{{.Size}}')
    Invoke-TkShow @('User the container runs as', 'x', 'docker', 'image', 'inspect', "$($Opt['image'])", '--format', '{{.Config.User}}')
    Invoke-TkShow @('Entrypoint', 'x', 'docker', 'image', 'inspect', "$($Opt['image'])", '--format', '{{.Config.Entrypoint}}')
    Invoke-TkShow @('Command', 'x', 'docker', 'image', 'inspect', "$($Opt['image'])", '--format', '{{.Config.Cmd}}')
    Invoke-TkShow @('Exposed ports', 'x', 'docker', 'image', 'inspect', "$($Opt['image'])", '--format', '{{range $p, $v := .Config.ExposedPorts}}{{$p}} {{end}}')
    Invoke-TkShow @('Layers', 'x', 'docker', 'image', 'inspect', "$($Opt['image'])", '--format', '{{len .RootFS.Layers}}')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
