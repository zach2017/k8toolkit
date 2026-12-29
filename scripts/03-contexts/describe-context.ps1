# =============================================================================
# describe-context.ps1 - Show the cluster address, user and sign-in method of one context, without secrets.
#
# Category  : 03-contexts (Kubernetes Contexts)
# Operation : local (no cluster change)
# Help      : .\describe-context.ps1 --help   (or describe-context.bat /?)
#
# Generated from registry/03-contexts.yaml by tools/generate.py.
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
  describe-context  (version 1.0.0, category 03-contexts)

PURPOSE
  Show the cluster address, user and sign-in method of one context, without
  secrets.

SIMPLE EXPLANATION
  A context is like the key ring for one particular store: it says which
  store you are talking to and who you are there. This script prints the
  full details of one context, including recent events, so you can read its
  whole story.

WHEN TO USE
  - A context misbehaves and the short list is not enough.
  - You want to see settings and recent events together.

USAGE
  Linux/macOS   ./describe-context.sh [OPTIONS]
  Windows       describe-context.bat [OPTIONS]
  PowerShell    .\describe-context.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Context to describe (default: the one in use)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./describe-context.sh
  Windows
    describe-context.bat

EXPECTED OUTPUT
  The kubeconfig entries of that context in YAML. kubectl replaces
  certificates, keys and tokens with DATA+OMITTED or REDACTED.

WHAT IT RUNS
  kubectl config view --context=<name> --minify

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Secrets are redacted by kubectl. An exec section shows which sign-in
  helper (for example kubelogin) is used.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  None in the cluster (reads the local kubeconfig).

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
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

RELATED SCRIPTS
  list-contexts, validate-context, check-kubeconfig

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
  docs/02-Kubernetes-Basics.md
  https://kubernetes.io/docs/concepts/configuration/organize-cluster-access-kubeconfig/
  https://kubernetes.io/docs/tasks/access-application-cluster/configure-access-multiple-clusters/
============================================================
'@
Initialize-Tk @{ Name = 'describe-context'; Purpose = 'Show the cluster address, user and sign-in method of one context, without secrets.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'ctx' 0 'Context to describe (default: the one in use)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not $Opt['name']) { $Opt['name'] = "$(Get-TkVal 'CTX')" }
    Invoke-TkK @('config', 'view', "--context=$($Opt['name'])", '--minify')
}

Start-Tk { Invoke-Main }
