# =============================================================================
# create-keycloak-client.ps1 - Create a client of one of four safe types - web (code flow with PKCE), service (client credentials), api (resource server) or public (browser app with PKCE).
#
# Category  : 26-keycloak-clients (Keycloak clients, scopes and mappers)
# Operation : CHANGE (modifies resources)
# Help      : .\create-keycloak-client.ps1 --help   (or create-keycloak-client.bat /?)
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
  create-keycloak-client  (version 1.0.0, category 26-keycloak-clients)

PURPOSE
  Create a client of one of four safe types - web (code flow with PKCE),
  service (client credentials), api (resource server) or public (browser app
  with PKCE).

SIMPLE EXPLANATION
  Registering a client is registering an application at the ID office: what
  it is called, whether it has its own password (secret), and to which
  address the office may send people back after checking them.

WHEN TO USE
  - You need a new Keycloak client.

USAGE
  Linux/macOS   ./create-keycloak-client.sh --client VALUE --type VALUE [OPTIONS]
  Windows       create-keycloak-client.bat --client VALUE --type VALUE [OPTIONS]
  PowerShell    .\create-keycloak-client.ps1 --client VALUE --type VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --client VALUE        Client ID
  --type VALUE          web: confidential, users sign in; service: signs in
                        as itself; api: only checks tokens; public: browser
                        or mobile app without a secret

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --redirect-uri VALUE  Exact address Keycloak may send users back to after
                        sign-in (repeatable; web and public)
  --web-origin VALUE    Origin allowed to call Keycloak from browser code
                        (repeatable)
  --post-logout-uri VALUE
                        Address users may be sent to after sign-out
  --root-url VALUE      Base address of the application
  --secret-name VALUE   Kubernetes Secret with the client secret (default:
                        CLIENT-oidc; web and service)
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
    ./create-keycloak-client.sh --client shop-web --type web --redirect-uri https://shop.demo.local/login/oauth2/code/keycloak --web-origin https://shop.demo.local --dry-run
    ./create-keycloak-client.sh --client shop-batch --type service
    ./create-keycloak-client.sh --client shop-api --type api
  Windows
    create-keycloak-client.bat --client shop-web --type web --redirect-uri https://shop.demo.local/login/oauth2/code/keycloak --web-origin https://shop.demo.local --dry-run
    create-keycloak-client.bat --client shop-batch --type service
    create-keycloak-client.bat --client shop-api --type api

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get secret <secret-name> -o name

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Runs the helper kc-admin.sh inside the Keycloak pod (kubectl exec). Needs
  the pods/exec permission in the Keycloak namespace.
  Keycloak has no dry run: --dry-run prints the command that WOULD run and
  changes nothing.
  web: Authorization Code flow with PKCE (S256) and a client secret. public:
  the same flow without a secret, for code that runs in the browser.
  service: Client Credentials - the application signs in as itself. api: a
  resource server that only validates tokens and never asks for one.
  Never enabled here: the password grant (the application would see users'
  passwords) and the implicit flow (tokens in the address bar).
  The redirect URI must match EXACTLY what the application sends; Spring
  Security uses BASE-URL/login/oauth2/code/REGISTRATION-ID.
  The client secret is read from the Kubernetes Secret and sent to the pod
  on standard input. It never appears in output, in logs or on a command
  line.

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
  - Resource missing (exit 6): no resource with that name in the namespace.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  create-keycloak-client-secret, list-keycloak-clients,
  describe-keycloak-client, configure-keycloak-audience,
  configure-keycloak-redirect-uri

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
Initialize-Tk @{ Name = 'create-keycloak-client'; Purpose = 'Create a client of one of four safe types - web (code flow with PKCE), service (client credentials), api (resource server) or public (browser app with PKCE).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'client' 'value' '' 'name' 1 'Client ID'
Add-TkArg 'type' 'value' '' 'enum:web,service,api,public' 1 'web: confidential, users sign in; service: signs in as itself; api: only checks tokens; public: browser or mobile app without a secret'
Add-TkArg 'redirect-uri' 'multi' '' 'url' 0 'Exact address Keycloak may send users back to after sign-in (repeatable; web and public)'
Add-TkArg 'web-origin' 'multi' '' 'url' 0 'Origin allowed to call Keycloak from browser code (repeatable)'
Add-TkArg 'post-logout-uri' 'value' '' 'url' 0 'Address users may be sent to after sign-out'
Add-TkArg 'root-url' 'value' '' 'url' 0 'Base address of the application'
Add-TkArg 'secret-name' 'value' '' 'k8sname' 0 'Kubernetes Secret with the client secret (default: CLIENT-oidc; web and service)'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_client_json = (@'
{
  "clientId": %{client|q},
  "name": %{client|q},
  "enabled": true,
  "protocol": "openid-connect",
  "publicClient": %{f-public},
  "bearerOnly": false,
  "standardFlowEnabled": %{f-standard},
  "implicitFlowEnabled": false,
  "directAccessGrantsEnabled": false,
  "serviceAccountsEnabled": %{f-service},
  "frontchannelLogout": true,
  "rootUrl": %{root-url|q}, #?root-url
  "redirectUris": [ #?redirect-uri
    %{item|q}, #*redirect-uri
    %{last-redirect|q} #?redirect-uri
  ], #?redirect-uri
  "redirectUris": [], #?!redirect-uri
  "webOrigins": [ #?web-origin
    %{item|q}, #*web-origin
    %{last-origin|q} #?web-origin
  ], #?web-origin
  "webOrigins": [], #?!web-origin
  "attributes": {
    "pkce.code.challenge.method": "S256", #?pkce
    "post.logout.redirect.uris": %{post-logout-uri|q}, #?post-logout-uri
    "oauth2.device.authorization.grant.enabled": "false"
  }
}
'@) -replace "`r", ''

function Invoke-Main {
    if (-not $Opt['secret-name']) { $Opt['secret-name'] = "$($Opt['client'])-oidc" }
    $Opt['f-public'] = 'false'
    $Opt['f-standard'] = 'false'
    $Opt['f-service'] = 'false'
    $Opt['pkce'] = ''
    $Opt['last-redirect'] = ''
    $Opt['last-origin'] = ''
    if ("$($Opt['type'])" -ceq 'web') {
        $Opt['f-standard'] = 'true'
        $Opt['pkce'] = 'true'
    }
    if ("$($Opt['type'])" -ceq 'public') {
        $Opt['f-public'] = 'true'
        $Opt['f-standard'] = 'true'
        $Opt['pkce'] = 'true'
    }
    if ("$($Opt['type'])" -ceq 'service') {
        $Opt['f-service'] = 'true'
    }
    if (("$($Opt['type'])" -ceq 'web') -or ("$($Opt['type'])" -ceq 'public')) {
        if (-not $Opt['redirect-uri']) {
            Invoke-TkFail @('2', "A $($Opt['type']) client needs at least one --redirect-uri (the exact address users return to after sign-in).")
        }
    } else {
        if ($Opt['redirect-uri']) {
            Invoke-TkFail @('2', "A $($Opt['type']) client never sends users to a sign-in page, so it has no redirect URI.")
        }
    }
    foreach ($i in (Get-TkItems $Opt['redirect-uri'])) {
        $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
        if ($i.Contains('*')) { Stop-Tk 2 "Wildcard redirect URIs are refused ($i). Give the exact address, for example https://app.demo.local/login/oauth2/code/keycloak" }
        $Opt['last-redirect'] = "$($i)"
    }
    foreach ($i in (Get-TkItems $Opt['web-origin'])) {
        $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
        if ($i.Contains('*')) { Stop-Tk 2 "Wildcard web origins are refused ($i)." }
        $Opt['last-origin'] = "$($i)"
    }
    if ((Test-TkOk @('fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'clients', "$($Opt['realm'])", "$($Opt['client'])"))) {
        Invoke-TkNote @("Client $($Opt['client']) already exists in realm $($Opt['realm']). Nothing was changed (use update-keycloak-client or configure-keycloak-redirect-uri).")
    } else {
        if (("$($Opt['type'])" -ceq 'web') -or ("$($Opt['type'])" -ceq 'service')) {
            if (-not (Test-TkOk @('kn', 'get', 'secret', "$($Opt['secret-name'])", '-o', 'name'))) {
                Invoke-TkFail @('6', "Secret $($Opt['secret-name']) is missing in namespace $(Get-TkVal 'NS'). Run create-keycloak-client-secret --client $($Opt['client']) first: the client secret comes from there.")
            }
        }
        Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/client.json", $Tpl_client_json)
        Invoke-TkKcFile @("$(Get-TkVal 'NS')", "$(Get-TkVal 'TMP')/client.json", 'create', 'clients', '-r', "$($Opt['realm'])", '-f', '-')
        if (("$($Opt['type'])" -ceq 'web') -or ("$($Opt['type'])" -ceq 'service')) {
            Invoke-TkKcSecret @("$(Get-TkVal 'NS')", '', "$(Get-TkVal 'NS')/$($Opt['secret-name'])", 'client-secret', 'set-client-secret', "$($Opt['realm'])", "$($Opt['client'])")
        }
        if (-not $Opt['dry-run']) {
            Invoke-TkNote @("Client $($Opt['client']) ($($Opt['type'])) was created in realm $($Opt['realm']).")
        }
    }
}

Start-Tk { Invoke-Main }
