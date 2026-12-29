# =============================================================================
# run-mtls-tests.ps1 - Test mutual TLS - in the mesh (sidecars) and in the Java applications (their own certificates).
#
# Category  : 42-testing (Testing and Script Catalog)
# Operation : read-only
# Help      : .\run-mtls-tests.ps1 --help   (or run-mtls-tests.bat /?)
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
  run-mtls-tests  (version 1.0.0, category 42-testing)

PURPOSE
  Test mutual TLS - in the mesh (sidecars) and in the Java applications
  (their own certificates).

SIMPLE EXPLANATION
  Tests are like the opening checklist: try every till and every door before
  customers arrive. This script runs a sequence of steps.

WHEN TO USE
  - You want the whole flow, not a single task.

USAGE
  Linux/macOS   ./run-mtls-tests.sh [OPTIONS]
  Windows       run-mtls-tests.bat [OPTIONS]
  PowerShell    .\run-mtls-tests.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --service VALUE       Service used for the tests [default:
                        java-api-server]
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
    ./run-mtls-tests.sh --namespace demo
  Windows
    run-mtls-tests.bat --namespace demo

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  test: verify-mtls --namespace <ns>
  test: test-mtls-success --namespace <ns> --service <service> --path /api/hello
  test: test-mtls-rejection --namespace <ns> --service <service> --path /api/hello
  test: test-java-mtls --namespace <ns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Use a test cluster (Kind, Docker Desktop, a dedicated cluster). The script
  prints the target context first.
  The tests only read from the cluster. They never restart, scale or delete
  anything.
  Needs the mutual TLS part of the demonstration (run-mtls-demo, or
  run-complete-demo --with-mtls).
  Results are written to output/test-results/SUITE.tsv; the complete output
  of every test is in output/test-results/SUITE/. generate-test-report
  prints them.
  Exit code 0: everything passed. 15: at least one test failed. 19: nothing
  failed, but some tests could not be carried out here (NOT RUN).
  An HTTP 200 alone proves nothing about mutual TLS. These tests compare a
  call that must work with calls that must fail, and read the identity the
  server saw.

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
  verify-mtls, test-java-mtls, diagnose-mtls, run-security-tests,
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
Initialize-Tk @{ Name = 'run-mtls-tests'; Purpose = 'Test mutual TLS - in the mesh (sidecars) and in the Java applications (their own certificates).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'service' 'value' 'java-api-server' 'k8sname' 0 'Service used for the tests'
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
    Invoke-TkSuiteBegin @('mtls', 'Mutual TLS tests')
    Invoke-TkSuiteTest @('The namespace requires mutual TLS and the workloads have sidecars', 'verify-mtls', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkSuiteTest @('A call from inside the mesh is accepted', 'test-mtls-success', '--namespace', "$(Get-TkVal 'NS')", '--service', "$($Opt['service'])", '--path', '/api/hello')
    Invoke-TkSuiteTest @('A call without a mesh identity is rejected', 'test-mtls-rejection', '--namespace', "$(Get-TkVal 'NS')", '--service', "$($Opt['service'])", '--path', '/api/hello')
    Invoke-TkSuiteTest @('Java mutual TLS: a trusted client is accepted, an unknown or missing certificate and a wrong server are rejected', 'test-java-mtls', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkSuiteEnd @()
}

Start-Tk { Invoke-Main }
