# =============================================================================
# delete-secret.ps1 - Delete a Secret after an explicit confirmation, warning when pods still use it.
#
# Category  : 14-secrets (Secrets)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\delete-secret.ps1 --help   (or delete-secret.bat /?)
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
  delete-secret  (version 1.0.0, category 14-secrets)

PURPOSE
  Delete a Secret after an explicit confirmation, warning when pods still
  use it.

SIMPLE EXPLANATION
  A Secret is like the safe in the back office: it holds keys and codes. In
  Kubernetes the contents are only encoded (base64), not encrypted, so treat
  access to it like access to the safe. This script removes Secrets after
  asking for confirmation.

WHEN TO USE
  - The Secret is no longer needed.

USAGE
  Linux/macOS   ./delete-secret.sh --secret VALUE [OPTIONS]
  Windows       delete-secret.bat --secret VALUE [OPTIONS]
  PowerShell    .\delete-secret.ps1 --secret VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --secret VALUE        Secret name

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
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
    ./delete-secret.sh --namespace demo --secret demo-credentials --dry-run
    ./delete-secret.sh --namespace demo --secret demo-credentials
  Windows
    delete-secret.bat --namespace demo --secret demo-credentials --dry-run
    delete-secret.bat --namespace demo --secret demo-credentials

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get secret <secret> -o name
  kubectl get pods -o go-template=<fields>
  kubectl get secret <secret> -o jsonpath={.type}
  kubectl delete secret <secret> (adds --dry-run=server with --dry-run)

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.
  Without --yes you must type the Secret name to confirm.
  Kubernetes keeps no copy: make sure the value exists in your secret
  manager before deleting.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list secret
  delete secret

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.
  - User cancellation (exit 18): the confirmation was answered with "no".

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  get-secrets, rotate-secret, delete-configmap, uninstall-helm-release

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
Initialize-Tk @{ Name = 'delete-secret'; Purpose = 'Delete a Secret after an explicit confirmation, warning when pods still use it.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'secret' 'value' '' 'k8sname' 1 'Secret name'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkExplicit @('secret')
    if (-not (Test-TkOk @('kn', 'get', 'secret', "$($Opt['secret'])", '-o', 'name'))) {
        Invoke-TkFail @('6', "Secret '$($Opt['secret'])' was not found in namespace '$(Get-TkVal 'NS')'.")
    }
    $Opt['users'] = Get-TkValueTry @('grep', '.', 'tpl', "{{range .items}}{{`$n := .metadata.name}}{{`$hit := false}}{{range .spec.volumes}}{{with .secret}}{{if eq .secretName `"$($Opt['secret'])`"}}{{`$hit = true}}{{end}}{{end}}{{with .projected}}{{range .sources}}{{with .secret}}{{if eq .name `"$($Opt['secret'])`"}}{{`$hit = true}}{{end}}{{end}}{{end}}{{end}}{{end}}{{range .spec.imagePullSecrets}}{{if eq .name `"$($Opt['secret'])`"}}{{`$hit = true}}{{end}}{{end}}{{range .spec.containers}}{{range .envFrom}}{{with .secretRef}}{{if eq .name `"$($Opt['secret'])`"}}{{`$hit = true}}{{end}}{{end}}{{end}}{{range .env}}{{with .valueFrom}}{{with .secretKeyRef}}{{if eq .name `"$($Opt['secret'])`"}}{{`$hit = true}}{{end}}{{end}}{{end}}{{end}}{{end}}{{if `$hit}}{{`$n}} {{end}}{{end}}", 'pods')
    if ($Opt['users']) {
        Invoke-TkWarn @("These pods use the Secret: $($Opt['users']). They keep running, but new or restarted pods will fail with CreateContainerConfigError or FailedMount.")
    }
    $Opt['stype'] = Get-TkValueTry @('kn', 'get', 'secret', "$($Opt['secret'])", '-o', 'jsonpath={.type}')
    if ("$($Opt['stype'])" -ceq 'helm.sh/release.v1') {
        Invoke-TkFail @('16', 'This Secret is Helm''s record of a release. Deleting it by hand corrupts the release; use uninstall-helm-release instead.')
    }
    Invoke-TkConfirmName @("$($Opt['secret'])", "Delete secret/$($Opt['secret']) in namespace $(Get-TkVal 'NS'). The values cannot be recovered from the cluster afterwards.")
    $Opt['yes'] = 'true'
    Invoke-TkDestroy @("Delete secret/$($Opt['secret'])", 'delete', 'secret', "$($Opt['secret'])")
}

Start-Tk { Invoke-Main }
