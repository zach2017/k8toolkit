# =============================================================================
# rotate-secret.ps1 - Replace the value of one key of a Secret with a new value from a file, a hidden prompt or a random generator.
#
# Category  : 14-secrets (Secrets)
# Operation : CHANGE (modifies resources)
# Help      : .\rotate-secret.ps1 --help   (or rotate-secret.bat /?)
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
  rotate-secret  (version 1.0.0, category 14-secrets)

PURPOSE
  Replace the value of one key of a Secret with a new value from a file, a
  hidden prompt or a random generator.

SIMPLE EXPLANATION
  Rotating a secret is changing the lock on the drawer: you put in a new key
  and take the old one out of use. Remember that everyone who used the old
  key - the application, the database - must be given the new one, or they
  are locked out.

WHEN TO USE
  - On a schedule, or after a suspected leak.

USAGE
  Linux/macOS   ./rotate-secret.sh --name VALUE --key VALUE [OPTIONS]
  Windows       rotate-secret.bat --name VALUE --key VALUE [OPTIONS]
  PowerShell    .\rotate-secret.ps1 --name VALUE --key VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Secret name
  --key VALUE           Key whose value is replaced

OPTIONAL ARGUMENTS
  --value-file VALUE    File that holds the new value (default: hidden
                        prompt)
  --generate VALUE      Generate a random value of this many letters and
                        digits instead
  --keep-newline        Store the file byte for byte (by default trailing
                        line breaks are removed)
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./rotate-secret.sh --namespace demo --name demo-credentials --key password --value-file ./secrets/new-password.txt
    ./rotate-secret.sh --namespace demo --name demo-credentials --key api-key --generate 40 --dry-run
  Windows
    rotate-secret.bat --namespace demo --name demo-credentials --key password --value-file .\secrets/new-password.txt
    rotate-secret.bat --namespace demo --name demo-credentials --key api-key --generate 40 --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get secret <name> -o name
  kubectl get secret <name> -o go-template=<fields>
  kubectl patch secret <name> --type=merge --patch-file=<tmp>/secret-patch.json (adds
  --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.
  The new value never appears on the command line, in the output or in the
  dry-run preview.
  --generate creates the value from the operating system's secure random
  source. Nobody sees it; the application reads it from the Secret.
  For Keycloak client secrets use rotate-keycloak-client-secret, which
  changes Keycloak and the Kubernetes Secret together.
  Base64 is an encoding, not encryption: anyone allowed to read the Secret
  can decode it. Limit access with RBAC (check-user-permission) and prefer
  an external secret manager for production (install-external-secrets,
  install-keyvault-csi-provider).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list secret
  patch secret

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
  check-secret-exists, restart-deployment, rotate-keycloak-client-secret,
  rotate-certificate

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
Initialize-Tk @{ Name = 'rotate-secret'; Purpose = 'Replace the value of one key of a Secret with a new value from a file, a hidden prompt or a random generator.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Secret name'
Add-TkArg 'key' 'value' '' 'str' 1 'Key whose value is replaced'
Add-TkArg 'value-file' 'value' '' 'file' 0 'File that holds the new value (default: hidden prompt)'
Add-TkArg 'generate' 'value' '' 'posint' 0 'Generate a random value of this many letters and digits instead'
Add-TkArg 'keep-newline' 'flag' '' '' 0 'Store the file byte for byte (by default trailing line breaks are removed)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not (Test-TkOk @('kn', 'get', 'secret', "$($Opt['name'])", '-o', 'name'))) {
        Invoke-TkFail @('6', "Secret '$($Opt['name'])' was not found in namespace '$(Get-TkVal 'NS')'.")
    }
    $Opt['managed'] = Get-TkValueTry @('tpl', '{{with .metadata.labels}}{{index . "app.kubernetes.io/managed-by"}}{{end}}', 'secret', "$($Opt['name'])")
    if ("$($Opt['managed'])" -ceq 'Helm') {
        Invoke-TkWarn @('This Secret belongs to a Helm release. If the chart writes this value, the next ''helm upgrade'' may put the old value back.')
    }
    Invoke-TkSecretPatchFile @("$(Get-TkVal 'TMP')/secret-patch.json", "$($Opt['key'])")
    Invoke-TkMutate @("Replace key '$($Opt['key'])' of secret/$($Opt['name']) (new value hidden)", 'patch', 'secret', "$($Opt['name'])", '--type=merge', "--patch-file=$(Get-TkVal 'TMP')/secret-patch.json")
    Invoke-TkNote @('Applications read environment variables only at start-up: restart them (restart-deployment). Mounted Secret files update by themselves within about a minute.')
    Invoke-TkNote @('Rotating the Kubernetes Secret does not change the password inside the database or in Keycloak. Change it there as well.')
}

Start-Tk { Invoke-Main }
