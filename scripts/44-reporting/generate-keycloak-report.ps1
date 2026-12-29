# =============================================================================
# generate-keycloak-report.ps1 - Write a report of Keycloak - installation, database, public address, realm objects and client secrets (names only).
#
# Category  : 44-reporting (Reports)
# Operation : read-only
# Help      : .\generate-keycloak-report.ps1 --help   (or generate-keycloak-report.bat /?)
#
# Generated from registry/44-reporting.yaml by tools/generate.py.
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
  generate-keycloak-report  (version 1.0.0, category 44-reporting)

PURPOSE
  Write a report of Keycloak - installation, database, public address, realm
  objects and client secrets (names only).

SIMPLE EXPLANATION
  A report is like the end-of-day summary for the manager: the important
  numbers on one page. This script collects information about the reports
  and writes a report you can save or share.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-keycloak-report.sh [OPTIONS]
  Windows       generate-keycloak-report.bat [OPTIONS]
  PowerShell    .\generate-keycloak-report.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --realm VALUE         Realm to describe [default: profile KEYCLOAK_REALM]
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
  --fail-on-warning     Return exit code 20 when warnings are found
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./generate-keycloak-report.sh --output-file ./reports/keycloak.md
    ./generate-keycloak-report.sh --realm demorealm --output html --output-file ./reports/keycloak.html
  Windows
    generate-keycloak-report.bat --output-file .\reports/keycloak.md
    generate-keycloak-report.bat --realm demorealm --output html --output-file .\reports/keycloak.html

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get statefulsets --selector=app.kubernetes.io/name=keycloak -o go-template=<fields>
  kubectl get statefulsets --namespace=<postgres_namespace>
  --selector=app.kubernetes.io/name=postgresql -o go-template=<fields>
  kubectl get secrets -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Save it: --output html --output-file ./reports/NAME.html (the folder must
  exist).
  Client secrets, passwords and tokens are never read for this report. User
  names are not listed either - only their number.
  Realm data comes from Keycloak's admin interface inside its pod; those
  lines show '(unavailable ...)' when Keycloak does not run or the
  administrator Secret is missing.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list statefulsets
  get, list secrets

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
  get-keycloak-status, diagnose-keycloak, list-keycloak-clients,
  validate-keycloak-realm, generate-sso-report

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
  docs/10-Script-Reference.md
  https://kubernetes.io/docs/reference/kubectl/quick-reference/
  https://prometheus.io/docs/prometheus/latest/querying/basics/
============================================================
'@
Initialize-Tk @{ Name = 'generate-keycloak-report'; Purpose = 'Write a report of Keycloak - installation, database, public address, realm objects and client secrets (names only).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'str' 0 'Realm to describe'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_names = (@'
{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Keycloak report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Realm', "$($Opt['realm'])")
    Invoke-TkField @('Public address', "https://$(Get-TkVal 'CFG.KEYCLOAK_HOST')")
    Invoke-TkField @('Generated', "$(Get-TkVal 'NOW')")
    Invoke-TkEvidence @('Keycloak (name, ready, image)', 'tpl', '{{range .items}}{{.metadata.name}}  ready {{or .status.readyReplicas 0}}/{{or .spec.replicas 0}}  {{range .spec.template.spec.containers}}{{.image}} {{end}}{{"\n"}}{{end}}', 'statefulsets', '--selector=app.kubernetes.io/name=keycloak')
    Invoke-TkEvidence @('Database (namespace/name, ready)', 'ctpl', '{{range .items}}{{.metadata.namespace}}/{{.metadata.name}}  ready {{or .status.readyReplicas 0}}/{{or .spec.replicas 0}}{{"\n"}}{{end}}', 'statefulsets', "--namespace=$(Get-TkVal 'CFG.POSTGRES_NAMESPACE')", '--selector=app.kubernetes.io/name=postgresql')
    Invoke-TkCheck @('Keycloak is ready', 'empty', '', '15', 'Keycloak is missing or not ready.', 'diagnose-keycloak', 'tpl', '{{if not .items}}not installed{{"\n"}}{{end}}{{range .items}}{{if ne (or .status.readyReplicas 0) (or .spec.replicas 0)}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}', 'statefulsets', '--selector=app.kubernetes.io/name=keycloak')
    Invoke-TkCheck @('The realm announces the public issuer', 'eq', "https://$(Get-TkVal 'CFG.KEYCLOAK_HOST')/realms/$($Opt['realm'])", '8', 'The issuer differs from the public address, or the realm does not exist.', 'check-keycloak-issuer', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'oidc', "$($Opt['realm'])", 'issuer')
    Invoke-TkEvidence @('Signing keys (key ids)', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'jwks', "$($Opt['realm'])")
    Invoke-TkEvidence @('Clients (client id, enabled, public, standard flow, direct grants, service accounts)', 'fn', 'tk_kc_table', "$(Get-TkVal 'NS')", 'clientId,enabled,publicClient,standardFlowEnabled,directAccessGrantsEnabled,serviceAccountsEnabled', 'clients', '-r', "$($Opt['realm'])")
    Invoke-TkEvidence @('Realm roles', 'fn', 'tk_kc_table', "$(Get-TkVal 'NS')", 'name', 'roles', '-r', "$($Opt['realm'])")
    Invoke-TkEvidence @('Groups', 'fn', 'tk_kc_table', "$(Get-TkVal 'NS')", 'name', 'groups', '-r', "$($Opt['realm'])")
    Invoke-TkStat @('Users', 'users', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'get', 'users/count', '-r', "$($Opt['realm'])")
    Invoke-TkWcheck @('No client allows the password grant', 'nomatch', '\ttrue\t(true|false)$', '20', 'Clients with ''direct access grants'' accept user passwords from applications. The toolkit keeps that off.', 'update-keycloak-client', 'fn', 'tk_kc_table', "$(Get-TkVal 'NS')", 'clientId,directAccessGrantsEnabled,serviceAccountsEnabled', 'clients', '-r', "$($Opt['realm'])")
    Invoke-TkEvidence @('Kubernetes Secrets in the namespace (names only)', 'tpl', $Tpl_names, 'secrets')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
