# =============================================================================
# create-keycloak-admin-secret.ps1 - Create the Secret with Keycloak's first administrator (user name and a generated or given password).
#
# Category  : 24-keycloak (Keycloak (installation and operation))
# Operation : CHANGE (modifies resources)
# Help      : .\create-keycloak-admin-secret.ps1 --help   (or create-keycloak-admin-secret.bat /?)
#
# Generated from registry/24-keycloak.yaml by tools/generate.py.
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
  create-keycloak-admin-secret  (version 1.0.0, category 24-keycloak)

PURPOSE
  Create the Secret with Keycloak's first administrator (user name and a
  generated or given password).

SIMPLE EXPLANATION
  This is the master key of the ID office. The script makes a new key, locks
  it straight into the safe (a Kubernetes Secret) and never shows it.
  Keycloak takes it from the safe when it starts for the first time.

WHEN TO USE
  - You need a new Secret.

USAGE
  Linux/macOS   ./create-keycloak-admin-secret.sh [OPTIONS]
  Windows       create-keycloak-admin-secret.bat [OPTIONS]
  PowerShell    .\create-keycloak-admin-secret.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Secret name [default: keycloak-admin]
  --username VALUE      Administrator user name [default: admin]
  --value-file VALUE    File that holds the password (default: generate one)
  --generate VALUE      Length of the generated password [default: 28]
  --keep-newline        Store the file byte for byte (by default trailing
                        line breaks are removed)
  --force               Replace the password of an existing Secret
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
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
    ./create-keycloak-admin-secret.sh --dry-run
    ./create-keycloak-admin-secret.sh
    ./create-keycloak-admin-secret.sh --value-file ./secrets/keycloak-admin-password.txt
  Windows
    create-keycloak-admin-secret.bat --dry-run
    create-keycloak-admin-secret.bat
    create-keycloak-admin-secret.bat --value-file .\secrets/keycloak-admin-password.txt

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get secret <name> -o name
  kubectl create secret generic <name> --from-literal=username=<username> --dry-run=client -o yaml |
  kubectl apply -f -
  kubectl patch secret <name> --type=merge --patch-file=<tmp>/admin-password.json (adds
  --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Keycloak reads this Secret only when it creates its FIRST administrator
  (KC_BOOTSTRAP_ADMIN_*). Changing the Secret later does not change the
  password inside Keycloak.
  For daily work create personal administrator accounts and keep this one
  for emergencies.
  A Secret is base64-encoded, not encrypted. Restrict who may read Secrets
  in this namespace (RBAC).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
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
  check-keycloak-prerequisites, install-keycloak,
  check-keycloak-admin-access, reset-keycloak-password, rotate-secret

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
  docs/19-Keycloak-Installation.md
  https://www.keycloak.org/server/configuration-production
  https://www.keycloak.org/server/hostname
  https://www.keycloak.org/server/reverseproxy
  https://www.keycloak.org/observability/health
============================================================
'@
Initialize-Tk @{ Name = 'create-keycloak-admin-secret'; Purpose = 'Create the Secret with Keycloak''s first administrator (user name and a generated or given password).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' 'keycloak-admin' 'k8sname' 0 'Secret name'
Add-TkArg 'username' 'value' 'admin' 'name' 0 'Administrator user name'
Add-TkArg 'value-file' 'value' '' 'file' 0 'File that holds the password (default: generate one)'
Add-TkArg 'generate' 'value' '28' 'posint' 0 'Length of the generated password'
Add-TkArg 'keep-newline' 'flag' '' '' 0 'Store the file byte for byte (by default trailing line breaks are removed)'
Add-TkArg 'force' 'flag' '' '' 0 'Replace the password of an existing Secret'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['exists'] = ''
    if ((Test-TkOk @('kn', 'get', 'secret', "$($Opt['name'])", '-o', 'name'))) {
        $Opt['exists'] = 'true'
    }
    if (($Opt['exists']) -and (-not $Opt['force'])) {
        Invoke-TkNote @("Secret $($Opt['name']) already exists in namespace $(Get-TkVal 'NS'). Nothing was changed: passwords are never replaced by accident.")
        Invoke-TkNote @('To set a new password use --force, then change it in Keycloak too (reset-keycloak-password in realm master).')
    } else {
        if ($Opt['value-file']) {
            $Opt['generate'] = ''
        }
        Invoke-TkEnsure @("Create or update secret/$($Opt['name']) (user name only; the password follows)", 'secret', 'generic', "$($Opt['name'])", "--from-literal=username=$($Opt['username'])")
        if (($Opt['dry-run']) -and (-not $Opt['exists'])) {
            Invoke-TkNote @('PREVIEW: the password would then be stored in the new Secret (value hidden).')
        } else {
            Invoke-TkSecretPatchFile @("$(Get-TkVal 'TMP')/admin-password.json", 'password')
            Invoke-TkMutate @("Store the password in secret/$($Opt['name']) (value hidden)", 'patch', 'secret', "$($Opt['name'])", '--type=merge', "--patch-file=$(Get-TkVal 'TMP')/admin-password.json")
        }
        if (-not $Opt['dry-run']) {
            Invoke-TkNote @('Stored. Nobody has seen the password. To sign in to the administration console read it yourself, on purpose:')
            Invoke-TkNote @("  kubectl get secret $($Opt['name']) --namespace $(Get-TkVal 'NS') -o jsonpath={.data.password} | base64 --decode")
        }
    }
}

Start-Tk { Invoke-Main }
