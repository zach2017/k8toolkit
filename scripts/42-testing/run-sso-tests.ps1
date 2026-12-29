# =============================================================================
# run-sso-tests.ps1 - Test sign-in from end to end - discovery, issuer, keys, public page, protected page, login, single sign-on, logout, session end, API tokens, service accounts.
#
# Category  : 42-testing (Testing and Script Catalog)
# Operation : read-only
# Help      : .\run-sso-tests.ps1 --help   (or run-sso-tests.bat /?)
#
# Generated from registry/42-testing.yaml by tools/generate.py.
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
  run-sso-tests  (version 1.0.0, category 42-testing)

PURPOSE
  Test sign-in from end to end - discovery, issuer, keys, public page,
  protected page, login, single sign-on, logout, session end, API tokens,
  service accounts.

SIMPLE EXPLANATION
  Tests are like the opening checklist: try every till and every door before
  customers arrive. This script runs a sequence of steps.

WHEN TO USE
  - You want the whole flow, not a single task.

USAGE
  Linux/macOS   ./run-sso-tests.sh [OPTIONS]
  Windows       run-sso-tests.bat [OPTIONS]
  PowerShell    .\run-sso-tests.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --fail-on-warning     Return exit code 20 when warnings are found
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
    ./run-sso-tests.sh --namespace demo
  Windows
    run-sso-tests.bat --namespace demo

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  test: check-oidc-discovery
  test: check-oidc-issuer --namespace <ns>
  test: check-jwks --namespace <ns>
  test: check-oidc-audience --namespace <ns>
  test: test-public-home --namespace <ns>
  test: test-protected-page --namespace <ns>
  test: test-oidc-login --namespace <ns>
  test: test-sso-login --namespace <ns>
  test: test-sso-logout --namespace <ns>
  test: test-session-expiration --namespace <ns>
  test: test-api-authentication --namespace <ns>
  test: test-client-credentials --namespace <ns>
  test: test-service-account-access --namespace <ns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Use a test cluster (Kind, Docker Desktop, a dedicated cluster). The script
  prints the target context first.
  The tests only read from the cluster. They never restart, scale or delete
  anything.
  Needs the complete demonstration in the namespace (run-complete-demo) and
  the test pod (deploy-curl-test-pod).
  Results are written to output/test-results/SUITE.tsv; the complete output
  of every test is in output/test-results/SUITE/. generate-test-report
  prints them.
  Exit code 0: everything passed. 15: at least one test failed. 19: nothing
  failed, but some tests could not be carried out here (NOT RUN).
  The sign-in tests are done with curl from the test pod, following the same
  redirects a browser follows. Passwords come from the Secret
  keycloak-demo-users; tokens are never printed.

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
  generate-sso-report, test-sso-login, test-sso-logout, run-security-tests,
  run-all-tests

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
  docs/37-Testing-Guide.md
  https://www.shellcheck.net/wiki/Home
  https://bats-core.readthedocs.io/en/stable/
  https://pester.dev/docs/quick-start
  https://helm.sh/docs/helm/helm_lint/
============================================================
'@
Initialize-Tk @{ Name = 'run-sso-tests'; Purpose = 'Test sign-in from end to end - discovery, issuer, keys, public page, protected page, login, single sign-on, logout, session end, API tokens, service accounts.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkNote @("Target context: $(Get-TkVal 'CTX')   Namespace: $(Get-TkVal 'NS')")
    Invoke-TkSuiteBegin @('sso', 'Single sign-on tests')
    Invoke-TkSuiteTest @('Keycloak publishes its sign-in addresses', 'check-oidc-discovery')
    Invoke-TkSuiteTest @('The issuer in tokens is the one the applications expect', 'check-oidc-issuer', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkSuiteTest @('The signing keys can be fetched', 'check-jwks', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkSuiteTest @('Tokens carry the audience of the API', 'check-oidc-audience', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkSuiteTest @('The home page is public', 'test-public-home', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkSuiteTest @('A protected page sends a browser to the sign-in page', 'test-protected-page', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkSuiteTest @('A user can sign in (Authorization Code with PKCE)', 'test-oidc-login', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkSuiteTest @('One sign-in opens the second application too', 'test-sso-login', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkSuiteTest @('Signing out ends the session everywhere', 'test-sso-logout', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkSuiteTest @('An expired session asks to sign in again', 'test-session-expiration', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkSuiteTest @('The API answers 401 without a valid token and never redirects', 'test-api-authentication', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkSuiteTest @('A program can sign in (Client Credentials)', 'test-client-credentials', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkSuiteTest @('The service account may read, and only read', 'test-service-account-access', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkSuiteEnd @()
    Invoke-TkNote @('Browser tests with real pages: tests/e2e (Playwright), see tests/e2e/README.md.')
}

Start-Tk { Invoke-Main }
