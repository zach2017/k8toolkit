# =============================================================================
# export-demo-user-credentials.ps1 - Write the demonstration users' passwords from the Kubernetes Secret into a private local file, so that you can sign in.
#
# Category  : 27-keycloak-users (Keycloak users, passwords and sessions)
# Operation : read-only
# Help      : .\export-demo-user-credentials.ps1 --help   (or export-demo-user-credentials.bat /?)
#
# Generated from registry/27-keycloak-users.yaml by tools/generate.py.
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
  export-demo-user-credentials  (version 1.0.0, category 27-keycloak-users)

PURPOSE
  Write the demonstration users' passwords from the Kubernetes Secret into a
  private local file, so that you can sign in.

SIMPLE EXPLANATION
  A Secret is like the safe in the back office: it holds keys and codes. In
  Kubernetes the contents are only encoded (base64), not encrypted, so treat
  access to it like access to the safe. This script saves a copy of the
  Secrets to a file.

WHEN TO USE
  - You want to keep, compare or share the current state.

USAGE
  Linux/macOS   ./export-demo-user-credentials.sh [OPTIONS]
  Windows       export-demo-user-credentials.bat [OPTIONS]
  PowerShell    .\export-demo-user-credentials.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Secret name [default: keycloak-demo-users]
  --credentials-file VALUE
                        File to write (user name and password per line)
                        [default: ./secrets/demo-users.txt]
  --force               Overwrite an existing file
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
  --yes                 Confirm an authorized change without prompting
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
    ./export-demo-user-credentials.sh --yes
    ./export-demo-user-credentials.sh --credentials-file ./secrets/demo-users.txt --force --yes
  Windows
    export-demo-user-credentials.bat --yes
    export-demo-user-credentials.bat --credentials-file .\secrets/demo-users.txt --force --yes

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl get secret <name> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  This is the ONE script that takes passwords out of the cluster, and only
  when you confirm it. The passwords are written to the file, never to the
  screen.
  The file is created with owner-only permissions. Each line is USERNAME, a
  tab, PASSWORD.
  Needs the permission to read Secrets in the Keycloak namespace.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list secret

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
  create-keycloak-demo-users-secret, reset-keycloak-password,
  test-oidc-login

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
  docs/20-Keycloak-Realm-Configuration.md
  https://www.keycloak.org/docs/latest/server_admin/#assembly-managing-users_server_administration_guide
  https://www.keycloak.org/docs/latest/server_admin/#managing-user-sessions
============================================================
'@
Initialize-Tk @{ Name = 'export-demo-user-credentials'; Purpose = 'Write the demonstration users'' passwords from the Kubernetes Secret into a private local file, so that you can sign in.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' 'keycloak-demo-users' 'k8sname' 0 'Secret name'
Add-TkArg 'credentials-file' 'value' './secrets/demo-users.txt' 'path' 0 'File to write (user name and password per line)'
Add-TkArg 'force' 'flag' '' '' 0 'Overwrite an existing file'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkConfirm @("This writes the demonstration passwords in CLEAR TEXT to $($Opt['credentials-file']) on this computer.")
    Invoke-TkSaveTo @("$($Opt['credentials-file'])", 'tpl', '{{range $k, $v := .data}}{{if ne $k "purpose"}}{{$k}}{{"\t"}}{{$v | base64decode}}{{"\n"}}{{end}}{{end}}', 'secret', "$($Opt['name'])")
    Invoke-TkWarn @("The file $($Opt['credentials-file']) holds clear-text passwords. It is readable only by you; delete it when you are done and never commit it (the project's .gitignore excludes the secrets folder).")
}

Start-Tk { Invoke-Main }
