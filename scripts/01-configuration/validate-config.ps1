# =============================================================================
# validate-config.ps1 - Check the effective configuration for missing or invalid values.
#
# Category  : 01-configuration (Configuration Profiles)
# Operation : local (no cluster change)
# Help      : .\validate-config.ps1 --help   (or validate-config.bat /?)
#
# Generated from registry/01-configuration.yaml by tools/generate.py.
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
  validate-config  (version 1.0.0, category 01-configuration)

PURPOSE
  Check the effective configuration for missing or invalid values.

SIMPLE EXPLANATION
  A configuration profile is like the opening-day checklist for one
  particular store: which doors, which tills, which opening hours. This
  script checks the settings against the rules before anything is applied.

WHEN TO USE
  - Before applying a change.
  - In a CI pipeline.

USAGE
  Linux/macOS   ./validate-config.sh [OPTIONS]
  Windows       validate-config.bat [OPTIONS]
  PowerShell    .\validate-config.ps1 [OPTIONS]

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
    ./validate-config.sh
    ./validate-config.sh --output json
    ./validate-config.sh --profile kind
    ./validate-config.sh --profile aks --output json
  Windows
    validate-config.bat
    validate-config.bat --output json
    validate-config.bat --profile kind
    validate-config.bat --profile aks --output json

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

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.

RELATED SCRIPTS
  display-config, initialize-config, check-prerequisites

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
  docs/04-Configuration-Profiles.md
  https://kubernetes.io/docs/concepts/configuration/organize-cluster-access-kubeconfig/
============================================================
'@
Initialize-Tk @{ Name = 'validate-config'; Purpose = 'Check the effective configuration for missing or invalid values.'; Deps = '' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('Configuration check')
    Invoke-TkField @('Profile', "$(Get-TkVal 'PROFILE')")
    Invoke-TkCheck @('PLATFORM is a known platform', 'ok', '', '14', 'PLATFORM must be one of docker-desktop, kind, aks, generic, onprem, airgap.', 'list-config-profiles', 'fn', 'tk_config_check', 'PLATFORM', 'enum:docker-desktop,kind,aks,generic,onprem,airgap')
    Invoke-TkCheck @('ISTIO_NAMESPACE is a valid namespace name', 'ok', '', '14', 'Namespace names use lower-case letters, digits and dashes.', '', 'fn', 'tk_config_check', 'ISTIO_NAMESPACE', 'label')
    Invoke-TkCheck @('ISTIO_GATEWAY_NAMESPACE is a valid namespace name', 'ok', '', '14', 'Namespace names use lower-case letters, digits and dashes.', '', 'fn', 'tk_config_check', 'ISTIO_GATEWAY_NAMESPACE', 'label')
    Invoke-TkCheck @('KEYCLOAK_NAMESPACE is a valid namespace name', 'ok', '', '14', 'Namespace names use lower-case letters, digits and dashes.', '', 'fn', 'tk_config_check', 'KEYCLOAK_NAMESPACE', 'label')
    Invoke-TkCheck @('POSTGRES_NAMESPACE is a valid namespace name', 'ok', '', '14', 'Namespace names use lower-case letters, digits and dashes.', '', 'fn', 'tk_config_check', 'POSTGRES_NAMESPACE', 'label')
    Invoke-TkCheck @('KEDA_NAMESPACE is a valid namespace name', 'ok', '', '14', 'Namespace names use lower-case letters, digits and dashes.', '', 'fn', 'tk_config_check', 'KEDA_NAMESPACE', 'label')
    Invoke-TkCheck @('MONITORING_NAMESPACE is a valid namespace name', 'ok', '', '14', 'Namespace names use lower-case letters, digits and dashes.', '', 'fn', 'tk_config_check', 'MONITORING_NAMESPACE', 'label')
    Invoke-TkCheck @('KEYCLOAK_REALM is set', 'ok', '', '14', 'The realm name is needed by the Keycloak and SSO scripts.', '', 'fn', 'tk_config_check', 'KEYCLOAK_REALM', 'set')
    Invoke-TkCheck @('KEYCLOAK_HOST is a host name', 'ok', '', '14', 'Use a host name such as keycloak.demo.local (no scheme, no path).', '', 'fn', 'tk_config_check', 'KEYCLOAK_HOST', 'host')
    Invoke-TkCheck @('APPLICATION_HOST is a host name', 'ok', '', '14', 'Use a host name such as app.demo.local.', '', 'fn', 'tk_config_check', 'APPLICATION_HOST', 'host')
    Invoke-TkCheck @('API_HOST is a host name', 'ok', '', '14', 'Use a host name such as api.demo.local.', '', 'fn', 'tk_config_check', 'API_HOST', 'host')
    Invoke-TkCheck @('MTLS_MODE is STRICT or PERMISSIVE', 'ok', '', '14', 'Istio PeerAuthentication modes used by the toolkit.', '', 'fn', 'tk_config_check', 'MTLS_MODE', 'enum:STRICT,PERMISSIVE')
    Invoke-TkCheck @('OUTPUT_FORMAT is a known format', 'ok', '', '14', 'Use table, text, json, yaml, csv, markdown or html.', '', 'fn', 'tk_config_check', 'OUTPUT_FORMAT', 'enum:table,text,json,yaml,csv,markdown,html')
    Invoke-TkCheck @('LOG_LEVEL is a known level', 'ok', '', '14', 'Use DEBUG, INFO, WARN or ERROR.', '', 'fn', 'tk_config_check', 'LOG_LEVEL', 'enum:DEBUG,INFO,WARN,ERROR')
    Invoke-TkCheck @('DEFAULT_TIMEOUT is a number of seconds', 'ok', '', '14', 'Use a whole number such as 300.', '', 'fn', 'tk_config_check', 'DEFAULT_TIMEOUT', 'int')
    Invoke-TkWcheck @('REGISTRY_HOST looks like a registry host', 'ok', '', '14', 'Use host[:port] without a scheme, for example localhost:5001.', 'check-registry-access', 'fn', 'tk_config_check', 'REGISTRY_HOST', 'optional-host')
    if ("$(Get-TkVal 'CFG.PLATFORM')" -ceq 'aks') {
        Invoke-TkWcheck @('AZURE_RESOURCE_GROUP is set', 'ok', '', '14', 'The AKS scripts need the resource group (or pass --resource-group every time).', 'list-azure-resource-groups', 'fn', 'tk_config_check', 'AZURE_RESOURCE_GROUP', 'set')
        Invoke-TkWcheck @('AZURE_AKS_CLUSTER is set', 'ok', '', '14', 'The AKS scripts need the cluster name (or pass --cluster every time).', 'list-aks-clusters', 'fn', 'tk_config_check', 'AZURE_AKS_CLUSTER', 'set')
    }
    if ("$(Get-TkVal 'CFG.PLATFORM')" -ceq 'airgap') {
        Invoke-TkWcheck @('REGISTRY_HOST is set for the air-gapped profile', 'ok', '', '14', 'An internal registry is required when the cluster cannot reach the Internet.', 'check-internal-registry', 'fn', 'tk_config_check', 'REGISTRY_HOST', 'set')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
