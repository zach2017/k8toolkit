# =============================================================================
# create-keycloak-protocol-mapper.ps1 - Add a protocol mapper to a client - a rule that writes a claim into its tokens (audience, realm roles or groups).
#
# Category  : 26-keycloak-clients (Keycloak clients, scopes and mappers)
# Operation : CHANGE (modifies resources)
# Help      : .\create-keycloak-protocol-mapper.ps1 --help   (or create-keycloak-protocol-mapper.bat /?)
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
  create-keycloak-protocol-mapper  (version 1.0.0, category 26-keycloak-clients)

PURPOSE
  Add a protocol mapper to a client - a rule that writes a claim into its
  tokens (audience, realm roles or groups).

SIMPLE EXPLANATION
  A mapper is a stamp rule at the ID office: 'on every pass for this
  application, also print the holder's departments'. Without the rule the
  information exists in Keycloak but never reaches the token.

WHEN TO USE
  - You need a new Keycloak client.

USAGE
  Linux/macOS   ./create-keycloak-protocol-mapper.sh --client VALUE --type VALUE [OPTIONS]
  Windows       create-keycloak-protocol-mapper.bat --client VALUE --type VALUE [OPTIONS]
  PowerShell    .\create-keycloak-protocol-mapper.ps1 --client VALUE --type VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --client VALUE        Client ID
  --type VALUE          What the mapper adds

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --name VALUE          Name of the mapper (default: derived from the type)
  --audience VALUE      audience: the client ID to add to the aud claim
  --claim VALUE         realm-roles and groups: name of the claim (defaults:
                        roles, groups)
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
    ./create-keycloak-protocol-mapper.sh --client java-web-client --type audience --audience java-api-server --dry-run
    ./create-keycloak-protocol-mapper.sh --client java-web-client --type realm-roles --claim roles
    ./create-keycloak-protocol-mapper.sh --client java-web-client --type groups
  Windows
    create-keycloak-protocol-mapper.bat --client java-web-client --type audience --audience java-api-server --dry-run
    create-keycloak-protocol-mapper.bat --client java-web-client --type realm-roles --claim roles
    create-keycloak-protocol-mapper.bat --client java-web-client --type groups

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
  audience: adds a client ID to the aud claim, so that an API can check the
  token was meant for it.
  realm-roles: writes the user's realm roles as a flat list claim (default
  name 'roles'). Spring Security and Istio rules in this toolkit read that
  claim. Keycloak's own nested claim realm_access.roles exists as well.
  groups: writes the names of the user's groups (without the leading slash)
  as the claim 'groups'.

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
  configure-keycloak-audience, describe-keycloak-client, decode-jwt,
  allow-jwt-role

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
Initialize-Tk @{ Name = 'create-keycloak-protocol-mapper'; Purpose = 'Add a protocol mapper to a client - a rule that writes a claim into its tokens (audience, realm roles or groups).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'client' 'value' '' 'name' 1 'Client ID'
Add-TkArg 'type' 'value' '' 'enum:audience,realm-roles,groups' 1 'What the mapper adds'
Add-TkArg 'name' 'value' '' 'name' 0 'Name of the mapper (default: derived from the type)'
Add-TkArg 'audience' 'value' '' 'name' 0 'audience: the client ID to add to the aud claim'
Add-TkArg 'claim' 'value' '' 'str' 0 'realm-roles and groups: name of the claim (defaults: roles, groups)'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_mapper_audience = (@'
{
  "name": %{name|q},
  "protocol": "openid-connect",
  "protocolMapper": "oidc-audience-mapper",
  "config": {
    "included.client.audience": %{audience|q},
    "access.token.claim": "true",
    "id.token.claim": "false"
  }
}
'@) -replace "`r", ''

$Tpl_mapper_realm_roles = (@'
{
  "name": %{name|q},
  "protocol": "openid-connect",
  "protocolMapper": "oidc-usermodel-realm-role-mapper",
  "config": {
    "claim.name": %{claim|q},
    "jsonType.label": "String",
    "multivalued": "true",
    "access.token.claim": "true",
    "id.token.claim": "true",
    "userinfo.token.claim": "true"
  }
}
'@) -replace "`r", ''

$Tpl_mapper_groups = (@'
{
  "name": %{name|q},
  "protocol": "openid-connect",
  "protocolMapper": "oidc-group-membership-mapper",
  "config": {
    "claim.name": %{claim|q},
    "full.path": "false",
    "access.token.claim": "true",
    "id.token.claim": "true",
    "userinfo.token.claim": "true"
  }
}
'@) -replace "`r", ''

function Invoke-Main {
    if ("$($Opt['type'])" -ceq 'audience') {
        Invoke-TkRequire @('audience')
        if (-not $Opt['name']) { $Opt['name'] = "audience-$($Opt['audience'])" }
        $Opt['tplname'] = 'mapper-audience'
    }
    if ("$($Opt['type'])" -ceq 'realm-roles') {
        if (-not $Opt['claim']) { $Opt['claim'] = 'roles' }
        if (-not $Opt['name']) { $Opt['name'] = "realm-roles-$($Opt['claim'])" }
        $Opt['tplname'] = 'mapper-realm-roles'
    }
    if ("$($Opt['type'])" -ceq 'groups') {
        if (-not $Opt['claim']) { $Opt['claim'] = 'groups' }
        if (-not $Opt['name']) { $Opt['name'] = "groups-$($Opt['claim'])" }
        $Opt['tplname'] = 'mapper-groups'
    }
    $Opt['cid'] = Get-TkValue @('fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'clients', "$($Opt['realm'])", "$($Opt['client'])")
    $Opt['have'] = Get-TkValueTry @('grep', "^$($Opt['name'])`$", 'fn', 'tk_kc_table', "$(Get-TkVal 'NS')", 'name', "clients/$($Opt['cid'])/protocol-mappers/models", '-r', "$($Opt['realm'])")
    if ($Opt['have']) {
        Invoke-TkNote @("Mapper $($Opt['name']) already exists on client $($Opt['client']). Nothing was changed.")
    } else {
        if ("$($Opt['type'])" -ceq 'audience') {
            Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/mapper.json", $Tpl_mapper_audience)
        }
        if ("$($Opt['type'])" -ceq 'realm-roles') {
            Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/mapper.json", $Tpl_mapper_realm_roles)
        }
        if ("$($Opt['type'])" -ceq 'groups') {
            Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/mapper.json", $Tpl_mapper_groups)
        }
        Invoke-TkKcFile @("$(Get-TkVal 'NS')", "$(Get-TkVal 'TMP')/mapper.json", 'create', "clients/$($Opt['cid'])/protocol-mappers/models", '-r', "$($Opt['realm'])", '-f', '-')
        if (-not $Opt['dry-run']) {
            Invoke-TkNote @("Mapper $($Opt['name']) was added to client $($Opt['client']). It applies to tokens issued from now on.")
        }
    }
}

Start-Tk { Invoke-Main }
