# =============================================================================
# generate-sso-report.ps1 - Write one report about single sign-on - Keycloak addresses, issuer, keys, redirects, client credentials and the role table.
#
# Category  : 31-sso (Single Sign-On)
# Operation : read-only
# Help      : .\generate-sso-report.ps1 --help   (or generate-sso-report.bat /?)
#
# Generated from registry/31-sso.yaml by tools/generate.py.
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
  generate-sso-report  (version 1.0.0, category 31-sso)

PURPOSE
  Write one report about single sign-on - Keycloak addresses, issuer, keys,
  redirects, client credentials and the role table.

SIMPLE EXPLANATION
  Single sign-on is like showing your badge once at the staff entrance and
  then walking into every department without being asked again. This script
  collects information about the sign-on flows and writes a report you can
  save or share.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-sso-report.sh [OPTIONS]
  Windows       generate-sso-report.bat [OPTIONS]
  PowerShell    .\generate-sso-report.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --output-dir VALUE    Folder for the report files (created when missing)
                        [default: ./reports/sso]
  --skip-logins         Leave out the tests that sign users in (faster;
                        needed when the demonstration users were removed)
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --from-pod VALUE      Test pod that sends the requests
                        (deploy-curl-test-pod; inside a mesh:
                        deploy-mesh-test-pod and --from-pod tk-mesh-test)
                        [default: profile TEST_POD_NAME]
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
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
    ./generate-sso-report.sh --namespace demo
    ./generate-sso-report.sh --namespace demo --output-dir ./reports/sso-2026-01 --skip-logins
  Windows
    generate-sso-report.bat --namespace demo
    generate-sso-report.bat --namespace demo --output-dir .\reports/sso-2026-01 --skip-logins

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  toolkit script: check-oidc-discovery --namespace <ns> --realm <realm> --output html --output-file
  <output-dir>/01-discovery.html
  toolkit script: check-oidc-issuer --namespace <ns> --realm <realm> --output html --output-file
  <output-dir>/02-issuer.html
  toolkit script: check-jwks --namespace <ns> --realm <realm> --from-pod <from-pod> --output html
  --output-file <output-dir>/03-keys.html
  toolkit script: check-oidc-redirect --namespace <ns> --realm <realm> --from-pod <from-pod>
  --output html --output-file <output-dir>/04-redirect.html
  toolkit script: test-api-authentication --namespace <ns> --realm <realm> --from-pod <from-pod>
  --output html --output-file <output-dir>/05-api-authentication.html
  toolkit script: test-client-credentials --namespace <ns> --realm <realm> --from-pod <from-pod>
  --output html --output-file <output-dir>/06-client-credentials.html
  toolkit script: test-sso-login --namespace <ns> --realm <realm> --from-pod <from-pod> --output
  html --output-file <output-dir>/07-sign-in.html
  toolkit script: test-role-access --namespace <ns> --realm <realm> --from-pod <from-pod> --output
  html --output-file <output-dir>/08-role-access.html
  toolkit script: test-sso-logout --namespace <ns> --realm <realm> --from-pod <from-pod> --output
  html --output-file <output-dir>/09-logout.html

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Requests are sent with curl from a test pod inside the cluster
  (deploy-curl-test-pod). With STRICT mutual TLS use a pod with a sidecar:
  deploy-mesh-test-pod and --from-pod tk-mesh-test.
  Passwords and client secrets are read from Kubernetes Secrets and sent on
  standard input; they never appear on a command line, in a log or in the
  output.
  Each file is the output of one script of this category; run that script
  alone for a closer look.
  Exit code 19 means at least one check reported a problem; all reports are
  written anyway.
  The reports contain no passwords, client secrets or tokens.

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

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  test-sso-login, test-role-access, check-oidc-discovery,
  generate-keycloak-report, generate-full-platform-report, diagnose-sso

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
  docs/22-Single-Sign-On.md
  https://www.keycloak.org/securing-apps/oidc-layers
  https://docs.spring.io/spring-security/reference/servlet/oauth2/index.html
  https://istio.io/latest/docs/tasks/security/authorization/authz-custom/
  https://oauth2-proxy.github.io/oauth2-proxy/configuration/overview
============================================================
'@
Initialize-Tk @{ Name = 'generate-sso-report'; Purpose = 'Write one report about single sign-on - Keycloak addresses, issuer, keys, redirects, client credentials and the role table.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'output-dir' 'value' './reports/sso' 'path' 0 'Folder for the report files (created when missing)'
Add-TkArg 'skip-logins' 'flag' '' '' 0 'Leave out the tests that sign users in (faster; needed when the demonstration users were removed)'
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'from-pod' 'value' '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod that sends the requests (deploy-curl-test-pod; inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test)'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not (Test-Path -LiteralPath $global:TkOpt['output-dir'])) { [void](New-Item -ItemType Directory -Force -Path $global:TkOpt['output-dir']) }
    $Opt['failed'] = ''
    Invoke-TkTrycall @('check-oidc-discovery', '--namespace', "$(Get-TkVal 'NS')", '--realm', "$($Opt['realm'])", '--output', 'html', '--output-file', "$($Opt['output-dir'])/01-discovery.html")
    if ("$($global:TkS.Rc)" -cne '0') {
        $Opt['failed'] = "$($Opt['failed']) discovery"
    }
    Invoke-TkTrycall @('check-oidc-issuer', '--namespace', "$(Get-TkVal 'NS')", '--realm', "$($Opt['realm'])", '--output', 'html', '--output-file', "$($Opt['output-dir'])/02-issuer.html")
    if ("$($global:TkS.Rc)" -cne '0') {
        $Opt['failed'] = "$($Opt['failed']) issuer"
    }
    Invoke-TkTrycall @('check-jwks', '--namespace', "$(Get-TkVal 'NS')", '--realm', "$($Opt['realm'])", '--from-pod', "$($Opt['from-pod'])", '--output', 'html', '--output-file', "$($Opt['output-dir'])/03-keys.html")
    if ("$($global:TkS.Rc)" -cne '0') {
        $Opt['failed'] = "$($Opt['failed']) keys"
    }
    Invoke-TkTrycall @('check-oidc-redirect', '--namespace', "$(Get-TkVal 'NS')", '--realm', "$($Opt['realm'])", '--from-pod', "$($Opt['from-pod'])", '--output', 'html', '--output-file', "$($Opt['output-dir'])/04-redirect.html")
    if ("$($global:TkS.Rc)" -cne '0') {
        $Opt['failed'] = "$($Opt['failed']) redirect"
    }
    Invoke-TkTrycall @('test-api-authentication', '--namespace', "$(Get-TkVal 'NS')", '--realm', "$($Opt['realm'])", '--from-pod', "$($Opt['from-pod'])", '--output', 'html', '--output-file', "$($Opt['output-dir'])/05-api-authentication.html")
    if ("$($global:TkS.Rc)" -cne '0') {
        $Opt['failed'] = "$($Opt['failed']) api-authentication"
    }
    Invoke-TkTrycall @('test-client-credentials', '--namespace', "$(Get-TkVal 'NS')", '--realm', "$($Opt['realm'])", '--from-pod', "$($Opt['from-pod'])", '--output', 'html', '--output-file', "$($Opt['output-dir'])/06-client-credentials.html")
    if ("$($global:TkS.Rc)" -cne '0') {
        $Opt['failed'] = "$($Opt['failed']) client-credentials"
    }
    if (-not $Opt['skip-logins']) {
        Invoke-TkTrycall @('test-sso-login', '--namespace', "$(Get-TkVal 'NS')", '--realm', "$($Opt['realm'])", '--from-pod', "$($Opt['from-pod'])", '--output', 'html', '--output-file', "$($Opt['output-dir'])/07-sign-in.html")
        if ("$($global:TkS.Rc)" -cne '0') {
            $Opt['failed'] = "$($Opt['failed']) sign-in"
        }
        Invoke-TkTrycall @('test-role-access', '--namespace', "$(Get-TkVal 'NS')", '--realm', "$($Opt['realm'])", '--from-pod', "$($Opt['from-pod'])", '--output', 'html', '--output-file', "$($Opt['output-dir'])/08-role-access.html")
        if ("$($global:TkS.Rc)" -cne '0') {
            $Opt['failed'] = "$($Opt['failed']) role-access"
        }
        Invoke-TkTrycall @('test-sso-logout', '--namespace', "$(Get-TkVal 'NS')", '--realm', "$($Opt['realm'])", '--from-pod', "$($Opt['from-pod'])", '--output', 'html', '--output-file', "$($Opt['output-dir'])/09-logout.html")
        if ("$($global:TkS.Rc)" -cne '0') {
            $Opt['failed'] = "$($Opt['failed']) logout"
        }
    }
    Invoke-TkSay @("Reports written to $($Opt['output-dir']) (one HTML file per check).")
    if ($Opt['failed']) {
        Invoke-TkFail @('19', "These checks reported problems:$($Opt['failed']). Open the matching files for the details.")
    }
    Invoke-TkNote @('All checks passed.')
}

Start-Tk { Invoke-Main }
