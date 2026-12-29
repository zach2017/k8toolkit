# =============================================================================
# verify-complete-demo.ps1 - Check the complete demonstration again without changing anything - applications, sign-in, roles, mesh security and scaling.
#
# Category  : 46-demos (Demonstrations)
# Operation : read-only
# Help      : .\verify-complete-demo.ps1 --help   (or verify-complete-demo.bat /?)
#
# Generated from registry/46-demos.yaml by tools/generate.py.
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
  verify-complete-demo  (version 1.0.0, category 46-demos)

PURPOSE
  Check the complete demonstration again without changing anything -
  applications, sign-in, roles, mesh security and scaling.

SIMPLE EXPLANATION
  A demonstration is like a guided tour of the store for new employees: the
  same steps, in order, with someone explaining. This script proves that the
  demonstration steps really work as intended, using evidence instead of
  assumptions.

WHEN TO USE
  - Right after an installation or change.
  - Before you tell someone it works.

USAGE
  Linux/macOS   ./verify-complete-demo.sh [OPTIONS]
  Windows       verify-complete-demo.bat [OPTIONS]
  PowerShell    .\verify-complete-demo.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --from-pod VALUE      Test pod that sends the requests (tk-curl-test when
                        there is no mesh) [default: tk-mesh-test]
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
    ./verify-complete-demo.sh --namespace demo
    ./verify-complete-demo.sh --namespace demo --from-pod tk-curl-test
  Windows
    verify-complete-demo.bat --namespace demo
    verify-complete-demo.bat --namespace demo --from-pod tk-curl-test

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  toolkit script: check-java-readiness --namespace <ns> --name <_>
  toolkit script: test-java-api --namespace <ns> --from-pod <from-pod>
  toolkit script: test-client-credentials --namespace <ns> --from-pod <from-pod>
  toolkit script: test-sso-login --namespace <ns> --from-pod <from-pod>
  toolkit script: test-role-access --namespace <ns> --from-pod <from-pod>
  kubectl get customresourcedefinition peerauthentications.security.istio.io -o name
  toolkit script: get-mtls-status --namespace <ns>
  kubectl get customresourcedefinition scaledobjects.keda.sh -o name
  toolkit script: get-scaled-objects --namespace <ns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Read-only: nothing is installed, restarted or deleted. The sign-in tests
  create sessions in Keycloak that end by themselves.
  Checks that do not apply (no Istio, no KEDA) are left out.
  Exit code 15 when any check found a problem.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list customresourcedefinition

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
  run-complete-demo, generate-full-platform-report, generate-sso-report,
  diagnose-namespace, get-deployment-inventory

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
  docs/45-Hands-On-Labs.md
  https://kubernetes.io/docs/concepts/overview/
  https://istio.io/latest/docs/setup/getting-started/
  https://www.keycloak.org/getting-started/getting-started-kube
============================================================
'@
Initialize-Tk @{ Name = 'verify-complete-demo'; Purpose = 'Check the complete demonstration again without changing anything - applications, sign-in, roles, mesh security and scaling.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'from-pod' 'value' 'tk-mesh-test' 'k8sname' 0 'Test pod that sends the requests (tk-curl-test when there is no mesh)'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['failed'] = ''
    $Opt['apps'] = 'java-home java-api-server java-web-client java-admin java-service-client'
    $global:TkOpt['apps'] = ([string]$global:TkOpt['apps']).Replace(' ', "`n")
    foreach ($i in (Get-TkItems $Opt['apps'])) {
        $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
        Invoke-TkSay @("=== $($i) ===")
        Invoke-TkTrycall @('check-java-readiness', '--namespace', "$(Get-TkVal 'NS')", '--name', "$($i)")
        if ("$($global:TkS.Rc)" -cne '0') {
            $global:TkOpt['failed'] = ([string]$global:TkOpt['failed'] + ' readiness:' + $i)
        }
    }
    Invoke-TkSay @('=== API ===')
    Invoke-TkTrycall @('test-java-api', '--namespace', "$(Get-TkVal 'NS')", '--from-pod', "$($Opt['from-pod'])")
    if ("$($global:TkS.Rc)" -cne '0') {
        $Opt['failed'] = "$($Opt['failed']) api"
    }
    Invoke-TkSay @('=== Sign-in of a program ===')
    Invoke-TkTrycall @('test-client-credentials', '--namespace', "$(Get-TkVal 'NS')", '--from-pod', "$($Opt['from-pod'])")
    if ("$($global:TkS.Rc)" -cne '0') {
        $Opt['failed'] = "$($Opt['failed']) client-credentials"
    }
    Invoke-TkSay @('=== Sign-in of a user ===')
    Invoke-TkTrycall @('test-sso-login', '--namespace', "$(Get-TkVal 'NS')", '--from-pod', "$($Opt['from-pod'])")
    if ("$($global:TkS.Rc)" -cne '0') {
        $Opt['failed'] = "$($Opt['failed']) sign-in"
    }
    Invoke-TkSay @('=== Role table ===')
    Invoke-TkTrycall @('test-role-access', '--namespace', "$(Get-TkVal 'NS')", '--from-pod', "$($Opt['from-pod'])")
    if ("$($global:TkS.Rc)" -cne '0') {
        $Opt['failed'] = "$($Opt['failed']) roles"
    }
    if ((Test-TkOk @('k', 'get', 'customresourcedefinition', 'peerauthentications.security.istio.io', '-o', 'name'))) {
        Invoke-TkSay @('=== Mutual TLS ===')
        Invoke-TkTrycall @('get-mtls-status', '--namespace', "$(Get-TkVal 'NS')")
        if ("$($global:TkS.Rc)" -cne '0') {
            $Opt['failed'] = "$($Opt['failed']) mtls"
        }
    }
    if ((Test-TkOk @('k', 'get', 'customresourcedefinition', 'scaledobjects.keda.sh', '-o', 'name'))) {
        Invoke-TkSay @('=== Autoscaling ===')
        Invoke-TkTrycall @('get-scaled-objects', '--namespace', "$(Get-TkVal 'NS')")
        if ("$($global:TkS.Rc)" -cne '0') {
            $Opt['failed'] = "$($Opt['failed']) keda"
        }
    }
    if ($Opt['failed']) {
        Invoke-TkFail @('15', "Problems were found in:$($Opt['failed']). Scroll up to the matching section; every failed check names the scripts to look further.")
    }
    Invoke-TkNote @('Everything that was checked is in order. No resources were changed.')
}

Start-Tk { Invoke-Main }
