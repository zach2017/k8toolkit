# =============================================================================
# configure-keycloak-redirect-uri.ps1 - Replace the redirect URIs (and optionally web origins and root URL) of a client.
#
# Category  : 26-keycloak-clients (Keycloak clients, scopes and mappers)
# Operation : CHANGE (modifies resources)
# Help      : .\configure-keycloak-redirect-uri.ps1 --help   (or configure-keycloak-redirect-uri.bat /?)
#
# Generated from registry/26-keycloak-clients.yaml by tools/generate.py.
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
  configure-keycloak-redirect-uri  (version 1.0.0, category 26-keycloak-clients)

PURPOSE
  Replace the redirect URIs (and optionally web origins and root URL) of a
  client.

SIMPLE EXPLANATION
  The redirect URI is the return address on the envelope with the login
  result. If anyone could write any return address, a thief could have your
  login code sent to himself. That is why the address must be registered
  exactly, and why wildcards are refused.

WHEN TO USE
  - After installing a component.
  - When wiring two components together.

USAGE
  Linux/macOS   ./configure-keycloak-redirect-uri.sh --client VALUE --redirect-uri VALUE [OPTIONS]
  Windows       configure-keycloak-redirect-uri.bat --client VALUE --redirect-uri VALUE [OPTIONS]
  PowerShell    .\configure-keycloak-redirect-uri.ps1 --client VALUE --redirect-uri VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --client VALUE        Client ID
  --redirect-uri VALUE  Exact address users may be sent back to
                        (repeatable); replaces the current list

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --web-origin VALUE    Allowed browser origin (repeatable); replaces the
                        current list
  --root-url VALUE      Base address of the application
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
    ./configure-keycloak-redirect-uri.sh --client java-web-client --redirect-uri https://app.demo.local/login/oauth2/code/keycloak --web-origin https://app.demo.local --dry-run
    ./configure-keycloak-redirect-uri.sh --client java-web-client --redirect-uri https://app.example.com/login/oauth2/code/keycloak --root-url https://app.example.com
  Windows
    configure-keycloak-redirect-uri.bat --client java-web-client --redirect-uri https://app.demo.local/login/oauth2/code/keycloak --web-origin https://app.demo.local --dry-run
    configure-keycloak-redirect-uri.bat --client java-web-client --redirect-uri https://app.example.com/login/oauth2/code/keycloak --root-url https://app.example.com

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Runs the helper kc-admin.sh inside the Keycloak pod (kubectl exec). Needs
  the pods/exec permission in the Keycloak namespace.
  Keycloak has no dry run: --dry-run prints the command that WOULD run and
  changes nothing.
  The error 'Invalid parameter: redirect_uri' on the sign-in page means the
  application sent an address that is not in this list - compare scheme,
  host, port and path character by character.
  Host-based routing gives each application ONE redirect URI. With
  path-based routing the path prefix is part of it.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  describe-keycloak-client, create-keycloak-client, check-oidc-redirect,
  diagnose-keycloak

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
  https://www.keycloak.org/docs/latest/server_admin/#assembly-managing-clients_server_administration_guide
  https://www.keycloak.org/docs/latest/server_admin/#_protocol-mappers
  https://datatracker.ietf.org/doc/html/rfc7636
  https://datatracker.ietf.org/doc/html/rfc9700
============================================================
'@
Initialize-Tk @{ Name = 'configure-keycloak-redirect-uri'; Purpose = 'Replace the redirect URIs (and optionally web origins and root URL) of a client.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'client' 'value' '' 'name' 1 'Client ID'
Add-TkArg 'redirect-uri' 'multi' '' 'url' 1 'Exact address users may be sent back to (repeatable); replaces the current list'
Add-TkArg 'web-origin' 'multi' '' 'url' 0 'Allowed browser origin (repeatable); replaces the current list'
Add-TkArg 'root-url' 'value' '' 'url' 0 'Base address of the application'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_redirect_update = (@'
{
  "redirectUris": [
    %{item|q}, #*redirect-uri
    %{last-redirect|q}
  ],
  "webOrigins": [ #?web-origin
    %{item|q}, #*web-origin
    %{last-origin|q} #?web-origin
  ], #?web-origin
  "rootUrl": %{root-url|q}, #?root-url
  "clientId": %{client|q}
}
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['last-redirect'] = ''
    $Opt['last-origin'] = ''
    foreach ($i in (Get-TkItems $Opt['redirect-uri'])) {
        $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
        if ($i.Contains('*')) { Stop-Tk 2 "Wildcard redirect URIs are refused ($i). Give the exact address." }; if (-not ($i.StartsWith('https://') -or $i.StartsWith('http://localhost') -or $i.StartsWith('http://127.0.0.1'))) { Stop-Tk 2 "Redirect URIs must use https (plain http is only accepted for localhost): $i" }
        $Opt['last-redirect'] = "$($i)"
    }
    foreach ($i in (Get-TkItems $Opt['web-origin'])) {
        $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
        if ($i.Contains('*')) { Stop-Tk 2 "Wildcard web origins are refused ($i)." }
        $Opt['last-origin'] = "$($i)"
    }
    $Opt['cid'] = Get-TkValue @('fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'clients', "$($Opt['realm'])", "$($Opt['client'])")
    Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/redirect-update.json", $Tpl_redirect_update)
    Invoke-TkKcFile @("$(Get-TkVal 'NS')", "$(Get-TkVal 'TMP')/redirect-update.json", 'update', "clients/$($Opt['cid'])", '-r', "$($Opt['realm'])", '-m', '-f', '-')
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Redirect URIs of client $($Opt['client']) were replaced.")
    }
}

Start-Tk { Invoke-Main }
