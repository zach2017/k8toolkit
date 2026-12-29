# =============================================================================
# install-offline-components.ps1 - Check that everything is ready for an offline installation, then show the installation commands in order (the normal install scripts do the work).
#
# Category  : 47-airgap (Air-Gapped Installation)
# Operation : local (no cluster change)
# Help      : .\install-offline-components.ps1 --help   (or install-offline-components.bat /?)
#
# Generated from registry/47-airgap.yaml by tools/generate.py.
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
  install-offline-components  (version 1.0.0, category 47-airgap)

PURPOSE
  Check that everything is ready for an offline installation, then show the
  installation commands in order (the normal install scripts do the work).

SIMPLE EXPLANATION
  Before a ship leaves the harbour the captain walks the checklist: fuel,
  water, charts. Only when every box is ticked does the ship sail. This
  script is that walk - the sailing itself is done by the normal install
  scripts.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-offline-components.sh [OPTIONS]
  Windows       install-offline-components.bat [OPTIONS]
  PowerShell    .\install-offline-components.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --bundle-dir VALUE    Offline bundle to validate first (optional)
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
    ./install-offline-components.sh --profile airgap
    ./install-offline-components.sh --profile airgap --bundle-dir ./offline-bundle
  Windows
    install-offline-components.bat --profile airgap
    install-offline-components.bat --profile airgap --bundle-dir .\offline-bundle

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  toolkit script: validate-offline-bundle --bundle-dir <bundle-dir>
  toolkit script: check-internal-repositories
  toolkit script: check-internal-registry

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  This script changes nothing. It refuses to say 'ready' while a chart
  source or the registry is not configured, so that an installation cannot
  fall back to public sources unnoticed.
  Third-party charts take their image names from
  config/values/COMPONENT.airgap.yaml; write those with the table from
  rewrite-image-references.
  Fonts, scripts and styles of the demonstration applications are packaged
  in their images; they load nothing from the internet.

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).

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

RELATED SCRIPTS
  validate-offline-bundle, check-internal-registry,
  check-internal-repositories, rewrite-image-references, run-complete-demo,
  get-pod-images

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
  docs/35-Air-Gapped-Installation.md
  https://helm.sh/docs/topics/registries/
  https://docs.docker.com/reference/cli/docker/image/save/
  https://istio.io/latest/docs/setup/install/helm/
============================================================
'@
Initialize-Tk @{ Name = 'install-offline-components'; Purpose = 'Check that everything is ready for an offline installation, then show the installation commands in order (the normal install scripts do the work).'; Deps = '' } $TkHelp
Add-TkArg 'bundle-dir' 'value' '' 'dir' 0 'Offline bundle to validate first (optional)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['failed'] = ''
    if ($Opt['bundle-dir']) {
        Invoke-TkTrycall @('validate-offline-bundle', '--bundle-dir', "$($Opt['bundle-dir'])")
        if ("$($global:TkS.Rc)" -cne '0') {
            Invoke-TkFail @('8', 'The bundle did not pass validation. Nothing should be installed from it.')
        }
    }
    Invoke-TkTrycall @('check-internal-repositories')
    if ("$($global:TkS.Rc)" -cne '0') {
        $Opt['failed'] = "$($Opt['failed']) chart-or-maven-sources"
    }
    Invoke-TkTrycall @('check-internal-registry')
    if ("$($global:TkS.Rc)" -cne '0') {
        $Opt['failed'] = "$($Opt['failed']) registry"
    }
    if ($Opt['failed']) {
        Invoke-TkFail @('14', "Not ready for an offline installation:$($Opt['failed']). Fix the settings in your profile (config/airgap.env) first.")
    }
    Invoke-TkSay @('')
    Invoke-TkSay @('Ready. With these settings the normal scripts install from internal sources only. Suggested order:')
    Invoke-TkSay @('  1. check-prerequisites --with-cluster')
    Invoke-TkSay @('  2. run-complete-demo --profile airgap --namespace demo --dry-run     (read the plan; search it for public registry names)')
    Invoke-TkSay @('  3. run-complete-demo --profile airgap --namespace demo --skip-build  (images of the applications come from your registry)')
    Invoke-TkSay @('     or step by step: install-postgresql, install-istio-base, install-istiod, install-istio-gateway, install-keycloak ...')
    Invoke-TkSay @('  4. verify-complete-demo --namespace demo')
    Invoke-TkSay @('')
    Invoke-TkSay @('After installing, list every image the cluster really runs and look for public registries:')
    Invoke-TkSay @('  get-pod-images --all-namespaces')
}

Start-Tk { Invoke-Main }
