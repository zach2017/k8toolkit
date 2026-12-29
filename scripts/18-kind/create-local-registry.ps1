# =============================================================================
# create-local-registry.ps1 - Start a local container registry on localhost:5001 (or show that it already runs).
#
# Category  : 18-kind (Kind (local clusters))
# Operation : local (no cluster change)
# Help      : .\create-local-registry.ps1 --help   (or create-local-registry.bat /?)
#
# Generated from registry/18-kind.yaml by tools/generate.py.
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
  create-local-registry  (version 1.0.0, category 18-kind)

PURPOSE
  Start a local container registry on localhost:5001 (or show that it
  already runs).

SIMPLE EXPLANATION
  Kind is like a practice store built inside a warehouse: small, cheap and
  safe to experiment in. This script creates new Kind clusters from the
  options you give it.

WHEN TO USE
  - You need a new Kind cluster.

USAGE
  Linux/macOS   ./create-local-registry.sh [OPTIONS]
  Windows       create-local-registry.bat [OPTIONS]
  PowerShell    .\create-local-registry.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --registry-name VALUE Name of the registry container [default:
                        kind-registry]
  --registry-port VALUE Port of the registry on this computer [default:
                        5001]
  --image VALUE         Registry image (default: pinned in
                        config/versions.yaml)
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
    ./create-local-registry.sh
    ./create-local-registry.sh --registry-port 5001 --dry-run
  Windows
    create-local-registry.bat
    create-local-registry.bat --registry-port 5001 --dry-run

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  docker inspect --type=container <registry-name> --format {{.Name}}
  docker inspect --type=container <registry-name> --format {{.State.Running}}
  docker start <registry-name>
  docker run --detach --restart=always --publish=127.0.0.1:<registry-port>:5000 --network=bridge
  --name=<registry-name> <image>

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The registry is published on 127.0.0.1 only, so other computers on your
  network cannot reach it.
  It has no password and no TLS. That is acceptable for a registry that only
  this computer can reach; never expose it.
  Images are kept inside the container; removing the container removes them.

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
  connect-kind-registry, check-kind-registry, push-docker-image,
  load-image-into-kind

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
  https://kind.sigs.k8s.io/docs/user/quick-start/
  https://kind.sigs.k8s.io/docs/user/local-registry/
  https://kind.sigs.k8s.io/docs/user/loadbalancer/
============================================================
'@
Initialize-Tk @{ Name = 'create-local-registry'; Purpose = 'Start a local container registry on localhost:5001 (or show that it already runs).'; Deps = 'docker' } $TkHelp
Add-TkArg 'registry-name' 'value' 'kind-registry' 'name' 0 'Name of the registry container'
Add-TkArg 'registry-port' 'value' '5001' 'port' 0 'Port of the registry on this computer'
Add-TkArg 'image' 'value' '' 'image' 0 'Registry image (default: pinned in config/versions.yaml)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not $Opt['image']) { $Opt['image'] = "$(Get-TkVal 'VER.images.registry')" }
    if ((Test-TkOk @('x', 'docker', 'inspect', '--type=container', "$($Opt['registry-name'])", '--format', '{{.Name}}'))) {
        $Opt['running'] = Get-TkValueTry @('x', 'docker', 'inspect', '--type=container', "$($Opt['registry-name'])", '--format', '{{.State.Running}}')
        if ("$($Opt['running'])" -ceq 'true') {
            Invoke-TkNote @("Registry container '$($Opt['registry-name'])' is already running. Nothing to do.")
        } else {
            Invoke-TkExec @('docker', 'start', "$($Opt['registry-name'])")
            Invoke-TkNote @("Started the existing registry container '$($Opt['registry-name'])'.")
        }
    } else {
        Invoke-TkExec @('docker', 'run', '--detach', '--restart=always', "--publish=127.0.0.1:$($Opt['registry-port']):5000", '--network=bridge', "--name=$($Opt['registry-name'])", "$($Opt['image'])")
        Invoke-TkNote @("Registry started. It listens on 127.0.0.1:$($Opt['registry-port']) only (this computer).")
    }
    Invoke-TkNote @("Next: connect-kind-registry, then push images as localhost:$($Opt['registry-port'])/NAME:TAG.")
}

Start-Tk { Invoke-Main }
