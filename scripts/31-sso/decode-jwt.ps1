# =============================================================================
# decode-jwt.ps1 - Show what is written in a token (issuer, user, roles, audience, expiry) without printing the token itself.
#
# Category  : 31-sso (Single Sign-On)
# Operation : local (no cluster change)
# Help      : .\decode-jwt.ps1 --help   (or decode-jwt.bat /?)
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
  decode-jwt  (version 1.0.0, category 31-sso)

PURPOSE
  Show what is written in a token (issuer, user, roles, audience, expiry)
  without printing the token itself.

SIMPLE EXPLANATION
  A token is a hall pass with three parts: a header, the text of the pass,
  and a stamp. The text is not secret writing, only packed (base64). This
  script unpacks the text and reads it to you - who issued the pass, for
  whom, for which room and until when.

WHEN TO USE
  - You need to work with sign-on flows.

USAGE
  Linux/macOS   ./decode-jwt.sh --token-file VALUE [OPTIONS]
  Windows       decode-jwt.bat --token-file VALUE [OPTIONS]
  PowerShell    .\decode-jwt.ps1 --token-file VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --token-file VALUE    File that holds the token (see get-access-token)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
  --output VALUE        Output format: table, text, json, yaml, csv,
                        markdown, html (default: profile value, else table)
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
    ./decode-jwt.sh --token-file ./output/user1.token
    ./decode-jwt.sh --token-file ./output/service.token --output json
  Windows
    decode-jwt.bat --token-file .\output/user1.token
    decode-jwt.bat --token-file .\output/service.token --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A token is signed, not encrypted: anybody who holds it can read its
  content. That is why tokens must not end up in logs or chats.
  The token text is never printed, only the claims inside.
  The Bash version needs jq.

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
  get-access-token, diagnose-jwt, check-oidc-audience, check-oidc-issuer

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
Initialize-Tk @{ Name = 'decode-jwt'; Purpose = 'Show what is written in a token (issuer, user, roles, audience, expiry) without printing the token itself.'; Deps = '' } $TkHelp
Add-TkArg 'token-file' 'value' '' 'file' 1 'File that holds the token (see get-access-token)'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html' 0 'Output format: table, text, json, yaml, csv, markdown, html (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkTable @('CLAIM,VALUE', 'fn', 'tk_jwt_rows', "$($Opt['token-file'])")
    Invoke-TkNote @('The signature was NOT checked here: this only reads the token. Whether an application accepts it is tested by test-java-api and diagnose-jwt.')
}

Start-Tk { Invoke-Main }
