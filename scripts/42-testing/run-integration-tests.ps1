# =============================================================================
# run-integration-tests.ps1 - Test an installed demonstration from the outside in - cluster, DNS, workloads, routing configuration, the applications - reading only.
#
# Category  : 42-testing (Testing and Script Catalog)
# Operation : read-only
# Help      : .\run-integration-tests.ps1 --help   (or run-integration-tests.bat /?)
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
  run-integration-tests  (version 1.0.0, category 42-testing)

PURPOSE
  Test an installed demonstration from the outside in - cluster, DNS,
  workloads, routing configuration, the applications - reading only.

SIMPLE EXPLANATION
  Tests are like the opening checklist: try every till and every door before
  customers arrive. This script runs a sequence of steps.

WHEN TO USE
  - You want the whole flow, not a single task.

USAGE
  Linux/macOS   ./run-integration-tests.sh [OPTIONS]
  Windows       run-integration-tests.bat [OPTIONS]
  PowerShell    .\run-integration-tests.ps1 [OPTIONS]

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
    ./run-integration-tests.sh --namespace demo
    ./run-integration-tests.sh --profile kind --namespace demo
  Windows
    run-integration-tests.bat --namespace demo
    run-integration-tests.bat --profile kind --namespace demo

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  test: check-cluster-connectivity
  test: check-cluster-permissions
  test: check-core-dns
  test: validate-helm-chart --namespace <ns> --release tk-validate --chart
  <root>/helm/java-application --values <root>/helm/java-application/ci/test-values.yaml
  test: check-java-readiness --namespace <ns> --name java-home
  test: check-java-readiness --namespace <ns> --name java-api-server
  test: check-java-readiness --namespace <ns> --name java-web-client
  test: test-java-api --namespace <ns>
  test: analyze-istio --namespace <ns>
  test: check-network-policy --namespace <ns>
  test: verify-complete-demo --namespace <ns>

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
  verify-complete-demo, run-security-tests, run-sso-tests, run-all-tests,
  deploy-curl-test-pod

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
Initialize-Tk @{ Name = 'run-integration-tests'; Purpose = 'Test an installed demonstration from the outside in - cluster, DNS, workloads, routing configuration, the applications - reading only.'; Deps = 'kubectl' } $TkHelp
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
    Invoke-TkSuiteBegin @('integration', 'Integration tests against the cluster of the current context')
    Invoke-TkSuiteTest @('The cluster answers', 'check-cluster-connectivity')
    Invoke-TkSuiteTest @('This account may do what the toolkit needs', 'check-cluster-permissions')
    Invoke-TkSuiteTest @('Cluster DNS works', 'check-core-dns')
    Invoke-TkSuiteTest @('The application chart passes the validation of the API server', 'validate-helm-chart', '--namespace', "$(Get-TkVal 'NS')", '--release', 'tk-validate', '--chart', "$(Get-TkVal 'ROOT')/helm/java-application", '--values', "$(Get-TkVal 'ROOT')/helm/java-application/ci/test-values.yaml")
    Invoke-TkSuiteTest @('java-home is ready', 'check-java-readiness', '--namespace', "$(Get-TkVal 'NS')", '--name', 'java-home')
    Invoke-TkSuiteTest @('java-api-server is ready', 'check-java-readiness', '--namespace', "$(Get-TkVal 'NS')", '--name', 'java-api-server')
    Invoke-TkSuiteTest @('java-web-client is ready', 'check-java-readiness', '--namespace', "$(Get-TkVal 'NS')", '--name', 'java-web-client')
    Invoke-TkSuiteTest @('The API answers through its Service', 'test-java-api', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkSuiteTest @('Istio finds no configuration errors', 'analyze-istio', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkSuiteTest @('Network policies select existing pods', 'check-network-policy', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkSuiteTest @('The complete demonstration is in place', 'verify-complete-demo', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkSuiteEnd @()
}

Start-Tk { Invoke-Main }
