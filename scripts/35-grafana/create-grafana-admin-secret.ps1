# =============================================================================
# create-grafana-admin-secret.ps1 - Create the Secret with Grafana's administrator (user name and a generated or given password).
#
# Category  : 35-grafana (Grafana dashboards)
# Operation : CHANGE (modifies resources)
# Help      : .\create-grafana-admin-secret.ps1 --help   (or create-grafana-admin-secret.bat /?)
#
# Generated from registry/35-grafana.yaml by tools/generate.py.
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
  create-grafana-admin-secret  (version 1.0.0, category 35-grafana)

PURPOSE
  Create the Secret with Grafana's administrator (user name and a generated
  or given password).

SIMPLE EXPLANATION
  A Secret is like the safe in the back office: it holds keys and codes. In
  Kubernetes the contents are only encoded (base64), not encrypted, so treat
  access to it like access to the safe. This script creates new Secrets from
  the options you give it.

WHEN TO USE
  - You need a new Secret.

USAGE
  Linux/macOS   ./create-grafana-admin-secret.sh [OPTIONS]
  Windows       create-grafana-admin-secret.bat [OPTIONS]
  PowerShell    .\create-grafana-admin-secret.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Secret name [default: grafana-admin]
  --username VALUE      Administrator user name [default: admin]
  --value-file VALUE    File that holds the password (default: generate one)
  --generate VALUE      Length of the generated password [default: 28]
  --keep-newline        Store the file byte for byte (by default trailing
                        line breaks are removed)
  --force               Replace the password of an existing Secret
  --namespace VALUE     Namespace of the component (default: profile value
                        MONITORING_NAMESPACE)
  --dry-run             Preview the change without applying it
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
    ./create-grafana-admin-secret.sh --dry-run
    ./create-grafana-admin-secret.sh
    ./create-grafana-admin-secret.sh --value-file ./secrets/grafana-admin-password.txt
  Windows
    create-grafana-admin-secret.bat --dry-run
    create-grafana-admin-secret.bat
    create-grafana-admin-secret.bat --value-file .\secrets/grafana-admin-password.txt

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get namespace <ns> -o name
  kubectl create namespace <ns> --dry-run=client -o yaml | kubectl apply -f -
  kubectl get secret <name> -o name
  kubectl create secret generic <name> --from-literal=admin-user=<username> --dry-run=client -o yaml
  | kubectl apply -f -
  kubectl patch secret <name> --type=merge --patch-file=<tmp>/admin-password.json (adds
  --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The password is generated on this computer and goes into the Secret
  through a private temporary file - never onto a command line and never
  onto the screen.
  A Kubernetes Secret is base64-encoded, not encrypted. Limit who may read
  Secrets in the monitoring namespace.
  Keys: admin-user and admin-password, the names the Grafana chart expects.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list namespace
  get, create, patch namespace
  get, list secret
  get, create, patch secret
  patch secret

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  install-prometheus, install-grafana, get-grafana-status,
  port-forward-grafana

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
  docs/28-Grafana-Dashboards.md
  https://grafana.com/docs/grafana/latest/administration/provisioning/
  https://github.com/grafana-community/helm-charts/tree/main/charts/grafana
  https://grafana.com/docs/grafana/latest/dashboards/
============================================================
'@
Initialize-Tk @{ Name = 'create-grafana-admin-secret'; Purpose = 'Create the Secret with Grafana''s administrator (user name and a generated or given password).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' 'grafana-admin' 'k8sname' 0 'Secret name'
Add-TkArg 'username' 'value' 'admin' 'name' 0 'Administrator user name'
Add-TkArg 'value-file' 'value' '' 'file' 0 'File that holds the password (default: generate one)'
Add-TkArg 'generate' 'value' '28' 'posint' 0 'Length of the generated password'
Add-TkArg 'keep-newline' 'flag' '' '' 0 'Store the file byte for byte (by default trailing line breaks are removed)'
Add-TkArg 'force' 'flag' '' '' 0 'Replace the password of an existing Secret'
Add-TkArg 'namespace' 'value' '@CFG:MONITORING_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value MONITORING_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['nsmissing'] = ''
    if (-not (Test-TkOk @('k', 'get', 'namespace', "$(Get-TkVal 'NS')", '-o', 'name'))) {
        $Opt['nsmissing'] = 'true'
    }
    Invoke-TkCensure @("Namespace $(Get-TkVal 'NS')", 'namespace', "$(Get-TkVal 'NS')")
    $Opt['exists'] = ''
    if ((Test-TkOk @('kn', 'get', 'secret', "$($Opt['name'])", '-o', 'name'))) {
        $Opt['exists'] = 'true'
    }
    if (($Opt['dry-run']) -and ($Opt['nsmissing'])) {
        Invoke-TkNote @("PREVIEW ONLY: namespace $(Get-TkVal 'NS') does not exist yet, so the API server cannot check the Secret that would be created in it. Nothing was changed.")
    } elseif (($Opt['exists']) -and (-not $Opt['force'])) {
        Invoke-TkNote @("Secret $($Opt['name']) already exists in namespace $(Get-TkVal 'NS'). Nothing was changed: passwords are never replaced by accident.")
        Invoke-TkNote @('Grafana reads the password only when its database is first created. To change it later, sign in and change it in Grafana, then store the new value here with --force.')
    } else {
        if ($Opt['value-file']) {
            $Opt['generate'] = ''
        }
        Invoke-TkEnsure @("Create or update secret/$($Opt['name']) (user name only; the password follows)", 'secret', 'generic', "$($Opt['name'])", "--from-literal=admin-user=$($Opt['username'])")
        if (($Opt['dry-run']) -and (-not $Opt['exists'])) {
            Invoke-TkNote @('PREVIEW: the password would then be stored in the new Secret (value hidden).')
        } else {
            Invoke-TkSecretPatchFile @("$(Get-TkVal 'TMP')/admin-password.json", 'admin-password')
            Invoke-TkMutate @("Store the password in secret/$($Opt['name']) (value hidden)", 'patch', 'secret', "$($Opt['name'])", '--type=merge', "--patch-file=$(Get-TkVal 'TMP')/admin-password.json")
        }
        if (-not $Opt['dry-run']) {
            Invoke-TkNote @('Stored. Nobody has seen the password. To sign in read it yourself, on purpose:')
            Invoke-TkNote @("  kubectl get secret $($Opt['name']) --namespace $(Get-TkVal 'NS') -o jsonpath={.data.admin-password} | base64 --decode")
        }
    }
}

Start-Tk { Invoke-Main }
