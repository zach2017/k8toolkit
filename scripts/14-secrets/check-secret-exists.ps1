# =============================================================================
# check-secret-exists.ps1 - Check that a Secret exists and holds the keys an application needs, without reading the values.
#
# Category  : 14-secrets (Secrets)
# Operation : read-only
# Help      : .\check-secret-exists.ps1 --help   (or check-secret-exists.bat /?)
#
# Generated from registry/14-secrets.yaml by tools/generate.py.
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
  check-secret-exists  (version 1.0.0, category 14-secrets)

PURPOSE
  Check that a Secret exists and holds the keys an application needs,
  without reading the values.

SIMPLE EXPLANATION
  A Secret is like the safe in the back office: it holds keys and codes. In
  Kubernetes the contents are only encoded (base64), not encrypted, so treat
  access to it like access to the safe. This script inspects the Secrets and
  tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-secret-exists.sh --secret VALUE [OPTIONS]
  Windows       check-secret-exists.bat --secret VALUE [OPTIONS]
  PowerShell    .\check-secret-exists.ps1 --secret VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --secret VALUE        Secret name

OPTIONAL ARGUMENTS
  --key VALUE           Key that must be present and not empty (repeatable)
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./check-secret-exists.sh --namespace demo --secret demo-credentials
    ./check-secret-exists.sh --namespace demo --secret demo-credentials --key username --key password
    ./check-secret-exists.sh --namespace keycloak --secret keycloak-db --key password --output json
  Windows
    check-secret-exists.bat --namespace demo --secret demo-credentials
    check-secret-exists.bat --namespace demo --secret demo-credentials --key username --key password
    check-secret-exists.bat --namespace keycloak --secret keycloak-db --key password --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get secret <secret> -o name
  kubectl get secret <secret> -o jsonpath={.type}
  kubectl get secret <secret> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  No secret value is printed, logged or placed on a command line by this
  script.
  A Secret must be in the same namespace as the pods that use it.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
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

RELATED SCRIPTS
  get-secret-keys, get-secrets, create-secret-from-file, diagnose-pod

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
  docs/32-Security-Best-Practices.md
  https://kubernetes.io/docs/concepts/configuration/secret/
  https://kubernetes.io/docs/concepts/security/secrets-good-practices/
  https://kubernetes.io/docs/tasks/administer-cluster/encrypt-data/
============================================================
'@
Initialize-Tk @{ Name = 'check-secret-exists'; Purpose = 'Check that a Secret exists and holds the keys an application needs, without reading the values.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'secret' 'value' '' 'k8sname' 1 'Secret name'
Add-TkArg 'key' 'multi' '' 'str' 0 'Key that must be present and not empty (repeatable)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('Secret check')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Secret', "$($Opt['secret'])")
    Invoke-TkCheck @('The Secret exists', 'ok', '', '6', 'No Secret with this name in the namespace. Pods that reference it fail with CreateContainerConfigError or FailedMount.', 'get-secrets create-secret-from-file create-secret-from-env', 'kn', 'get', 'secret', "$($Opt['secret'])", '-o', 'name')
    Invoke-TkShow @('Type', 'kn', 'get', 'secret', "$($Opt['secret'])", '-o', 'jsonpath={.type}')
    Invoke-TkShow @('Keys', 'tpl', '{{range $k, $v := .data}}{{$k}} {{end}}', 'secret', "$($Opt['secret'])")
    foreach ($i in (Get-TkItems $Opt['key'])) {
        $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
        Invoke-TkCheck @("Key '$($i)' is present and not empty", 'match', '^[1-9]', '6', 'The key is missing or its value is empty.', 'get-secret-keys rotate-secret', 'tpl', "{{`$v := `"`"}}{{with .data}}{{`$v = index . `"$($i)`"}}{{end}}{{if `$v}}{{len (base64decode `$v)}}{{else}}0{{end}} byte(s)", 'secret', "$($Opt['secret'])")
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
