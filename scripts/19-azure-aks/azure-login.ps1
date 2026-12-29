# =============================================================================
# azure-login.ps1 - Sign in to Azure with the Azure CLI (browser or device code).
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : local (no cluster change)
# Help      : .\azure-login.ps1 --help   (or azure-login.bat /?)
#
# Generated from registry/19-azure-aks.yaml by tools/generate.py.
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
  azure-login  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Sign in to Azure with the Azure CLI (browser or device code).

SIMPLE EXPLANATION
  Signing in to Azure is like showing your staff badge at the front desk of
  the head office: afterwards the doors you are allowed to use open for you.
  The sign-in happens on Microsoft's own page; this toolkit never sees your
  password.

WHEN TO USE
  - Before any AKS work.
  - When the session has expired.

USAGE
  Linux/macOS   ./azure-login.sh [OPTIONS]
  Windows       azure-login.bat [OPTIONS]
  PowerShell    .\azure-login.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --tenant VALUE        Microsoft Entra tenant ID or domain
  --use-device-code     Show a code to enter on another device instead of
                        opening a browser here
  --subscription VALUE  Azure subscription name or ID [default: profile
                        AZURE_SUBSCRIPTION_ID]
  --output VALUE        Output format: text (default: profile value, else
                        text)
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
    ./azure-login.sh
    ./azure-login.sh --tenant contoso.onmicrosoft.com
    ./azure-login.sh --use-device-code
  Windows
    azure-login.bat
    azure-login.bat --tenant contoso.onmicrosoft.com
    azure-login.bat --use-device-code

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  az login [--tenant=<tenant>] [--use-device-code] --output none

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  This changes the Azure CLI session stored in your user profile. It changes
  nothing in Azure.
  Use --use-device-code on servers and over SSH, where no browser can open.
  For pipelines use a service principal or managed identity configured by
  your platform team; do not put credentials on a command line.

REQUIRED DEPENDENCIES
  az

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): az not found on PATH.
  - Authentication failure (exit 10): the Azure CLI is not signed in.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-azure-login; then azure-login if the session expired.

RELATED SCRIPTS
  check-azure-login, set-azure-subscription, azure-logout,
  get-aks-credentials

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
  docs/08-Azure-AKS-Guide.md
  https://learn.microsoft.com/azure/aks/
  https://learn.microsoft.com/cli/azure/aks
  https://learn.microsoft.com/azure/aks/concepts-identity
  https://azure.github.io/kubelogin/
============================================================
'@
Initialize-Tk @{ Name = 'azure-login'; Purpose = 'Sign in to Azure with the Azure CLI (browser or device code).'; Deps = 'az' } $TkHelp
Add-TkArg 'tenant' 'value' '' 'str' 0 'Microsoft Entra tenant ID or domain'
Add-TkArg 'use-device-code' 'flag' '' '' 0 'Show a code to enter on another device instead of opening a browser here'
Add-TkArg 'subscription' 'value' '@CFG:AZURE_SUBSCRIPTION_ID' 'str' 0 'Azure subscription name or ID'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkNote @('Signing in with the Azure CLI. Your password is typed into Microsoft''s sign-in page, never into this script.')
    $a = @('az', 'login')
    if ($Opt['tenant']) { $a += "--tenant=$($Opt['tenant'])" }
    if ($Opt['use-device-code']) { $a += '--use-device-code' }
    $a += '--output'
    $a += 'none'
    Invoke-TkStream $a
    Invoke-TkNote @('Signed in. Check the active subscription with get-azure-account.')
}

Start-Tk { Invoke-Main } -Direct
