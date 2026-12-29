# =============================================================================
# cleanup-demo.ps1 - Remove what one demonstration created - its Helm releases, the objects the toolkit made in its namespace, test pods and load tests.
#
# Category  : 45-cleanup (Cleanup)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\cleanup-demo.ps1 --help   (or cleanup-demo.bat /?)
#
# Generated from registry/45-cleanup.yaml by tools/generate.py.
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
  cleanup-demo  (version 1.0.0, category 45-cleanup)

PURPOSE
  Remove what one demonstration created - its Helm releases, the objects the
  toolkit made in its namespace, test pods and load tests.

SIMPLE EXPLANATION
  A demonstration is like a guided tour of the store for new employees: the
  same steps, in order, with someone explaining. This script removes only
  what a demonstration created.

WHEN TO USE
  - You are finished with a demonstration.

USAGE
  Linux/macOS   ./cleanup-demo.sh --demo VALUE [OPTIONS]
  Windows       cleanup-demo.bat --demo VALUE [OPTIONS]
  PowerShell    .\cleanup-demo.ps1 --demo VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --demo VALUE          Name of the demonstration as shown by
                        get-deployment-inventory (basic, istio, keycloak,
                        sso, mtls, keda, monitoring, complete ...)

OPTIONAL ARGUMENTS
  --include-platform    Also remove the demonstration's releases OUTSIDE its
                        namespace (Istio, KEDA, Keycloak, PostgreSQL,
                        monitoring) - only those this demonstration
                        installed
  --delete-namespace    Also delete the namespace, if it carries the
                        toolkit's label
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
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
    ./cleanup-demo.sh --namespace demo --demo complete --dry-run
    ./cleanup-demo.sh --namespace demo --demo keda
    ./cleanup-demo.sh --namespace demo --demo complete --include-platform --delete-namespace
  Windows
    cleanup-demo.bat --namespace demo --demo complete --dry-run
    cleanup-demo.bat --namespace demo --demo keda
    cleanup-demo.bat --namespace demo --demo complete --include-platform --delete-namespace

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  toolkit script: stop-load-test --namespace <ns> [--context=<ctx>] [--dry-run]
  toolkit script: cleanup-load-tests --namespace <ns> --yes [--context=<ctx>] [--dry-run]
  toolkit script: cleanup-test-pods --namespace <ns> --yes [--context=<ctx>] [--dry-run]
  helm status <_v> --namespace=<_k>
  helm uninstall <_v> --namespace <_k> --wait
  kubectl delete
  deployments,statefulsets,jobs,cronjobs,services,configmaps,serviceaccounts,roles,rolebindings,horizontalpodautoscalers,poddisruptionbudgets,networkpolicies
  --selector=app.kubernetes.io/managed-by=k8s-platform-toolkit --ignore-not-found --wait=false (adds
  --dry-run=server with --dry-run)
  kubectl get customresourcedefinition virtualservices.networking.istio.io -o name
  kubectl delete
  virtualservices.networking.istio.io,destinationrules.networking.istio.io,serviceentries.networking.istio.io,peerauthentications.security.istio.io,requestauthentications.security.istio.io,authorizationpolicies.security.istio.io,telemetries.telemetry.istio.io
  --selector=app.kubernetes.io/managed-by=k8s-platform-toolkit --ignore-not-found (adds
  --dry-run=server with --dry-run)
  kubectl get customresourcedefinition scaledobjects.keda.sh -o name
  kubectl delete scaledobjects.keda.sh,scaledjobs.keda.sh,triggerauthentications.keda.sh
  --selector=app.kubernetes.io/managed-by=k8s-platform-toolkit --ignore-not-found (adds
  --dry-run=server with --dry-run)
  kubectl get namespace <ns> -o go-template=<fields>
  kubectl delete namespace <ns> --wait=false (adds --dry-run=server with --dry-run)

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: Everything the demonstration installed stops. With
  --include-platform the service mesh, the identity provider and monitoring
  installed by the demonstration are removed too..
  Administrator permissions: not required.
  Releases in the demonstration's namespace are removed after ONE
  confirmation. With --include-platform every shared component asks again,
  one by one, unless you passed --yes.
  Releases and objects that existed before the demonstration, or were
  created by something else, are not touched: only inventory entries of this
  demonstration and objects with the toolkit's label count.
  System namespaces are refused.
  --dry-run asks the API server what would be deleted and changes nothing.
  Secrets are kept so that passwords you may still need are not lost; delete
  them with delete-secret.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  delete on everything the release created; delete secrets (Helm release
  records)
  delete
  deployments,statefulsets,jobs,cronjobs,services,configmaps,serviceaccounts,roles,rolebindings,horizontalpodautoscalers,poddisruptionbudgets,networkpolicies
  get, list customresourcedefinition
  delete virtualservices
  delete scaledobjects
  get, list namespace
  delete namespace

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.
  - Helm failure (exit 13): the chart or release operation failed.
  - User cancellation (exit 18): the confirmation was answered with "no".

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  get-deployment-inventory, cleanup-test-pods, cleanup-load-tests,
  cleanup-demo-hosts, cleanup-complete-demo, uninstall-helm-release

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
  docs/38-Cleanup-Guide.md
  https://helm.sh/docs/helm/helm_uninstall/
  https://kubernetes.io/docs/concepts/architecture/garbage-collection/
============================================================
'@
Initialize-Tk @{ Name = 'cleanup-demo'; Purpose = 'Remove what one demonstration created - its Helm releases, the objects the toolkit made in its namespace, test pods and load tests.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'demo' 'value' '' 'name' 1 'Name of the demonstration as shown by get-deployment-inventory (basic, istio, keycloak, sso, mtls, keda, monitoring, complete ...)'
Add-TkArg 'include-platform' 'flag' '' '' 0 'Also remove the demonstration''s releases OUTSIDE its namespace (Istio, KEDA, Keycloak, PostgreSQL, monitoring) - only those this demonstration installed'
Add-TkArg 'delete-namespace' 'flag' '' '' 0 'Also delete the namespace, if it carries the toolkit''s label'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkGuardNamespace @("$(Get-TkVal 'NS')")
    $Opt['own'] = Get-TkValueTry @('fn', 'tk_inventory_rows', "$($Opt['demo'])", "$(Get-TkVal 'NS')")
    $Opt['all'] = Get-TkValueTry @('fn', 'tk_inventory_rows', "$($Opt['demo'])")
    Invoke-TkNote @("Demonstration '$($Opt['demo'])', namespace $(Get-TkVal 'NS'). Only resources this toolkit created are removed.")
    if (-not $Opt['all']) {
        Invoke-TkNote @("The inventory on this computer lists no Helm release for demonstration '$($Opt['demo'])' in this cluster (get-deployment-inventory).")
    }
    $Opt['wasyes'] = "$($Opt['yes'])"
    Invoke-TkConfirm @("Remove the resources of demonstration '$($Opt['demo'])' from namespace $(Get-TkVal 'NS').")
    $Opt['yes'] = 'true'
    $a = @('stop-load-test', '--namespace', "$(Get-TkVal 'NS')")
    if ($true) { $a += "--context=$(Get-TkVal 'CTX')" }
    if ($Opt['dry-run']) { $a += '--dry-run' }
    Invoke-TkTrycall $a
    $a = @('cleanup-load-tests', '--namespace', "$(Get-TkVal 'NS')", '--yes')
    if ($true) { $a += "--context=$(Get-TkVal 'CTX')" }
    if ($Opt['dry-run']) { $a += '--dry-run' }
    Invoke-TkTrycall $a
    $a = @('cleanup-test-pods', '--namespace', "$(Get-TkVal 'NS')", '--yes')
    if ($true) { $a += "--context=$(Get-TkVal 'CTX')" }
    if ($Opt['dry-run']) { $a += '--dry-run' }
    Invoke-TkTrycall $a
    foreach ($i in (Get-TkItems $Opt['own'])) {
        $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
        if ((Test-TkOk @('h', 'status', "$($iv)", "--namespace=$($ik)"))) {
            Invoke-TkHelmUninstall @("$($iv)", "$($ik)")
        } else {
            Invoke-TkNote @("Release $($iv) is already gone from namespace $($ik).")
        }
        Invoke-TkInventoryForget @("$($Opt['demo'])", "$($ik)", "$($iv)")
    }
    Invoke-TkMutate @("Delete the objects the toolkit created directly in namespace $(Get-TkVal 'NS') (label app.kubernetes.io/managed-by=k8s-platform-toolkit)", 'delete', 'deployments,statefulsets,jobs,cronjobs,services,configmaps,serviceaccounts,roles,rolebindings,horizontalpodautoscalers,poddisruptionbudgets,networkpolicies', '--selector=app.kubernetes.io/managed-by=k8s-platform-toolkit', '--ignore-not-found', '--wait=false')
    if ((Test-TkOk @('k', 'get', 'customresourcedefinition', 'virtualservices.networking.istio.io', '-o', 'name'))) {
        Invoke-TkMutate @("Delete the Istio objects the toolkit created directly in namespace $(Get-TkVal 'NS')", 'delete', 'virtualservices.networking.istio.io,destinationrules.networking.istio.io,serviceentries.networking.istio.io,peerauthentications.security.istio.io,requestauthentications.security.istio.io,authorizationpolicies.security.istio.io,telemetries.telemetry.istio.io', '--selector=app.kubernetes.io/managed-by=k8s-platform-toolkit', '--ignore-not-found')
    }
    if ((Test-TkOk @('k', 'get', 'customresourcedefinition', 'scaledobjects.keda.sh', '-o', 'name'))) {
        Invoke-TkMutate @("Delete the KEDA objects the toolkit created directly in namespace $(Get-TkVal 'NS')", 'delete', 'scaledobjects.keda.sh,scaledjobs.keda.sh,triggerauthentications.keda.sh', '--selector=app.kubernetes.io/managed-by=k8s-platform-toolkit', '--ignore-not-found')
    }
    if ($Opt['include-platform']) {
        foreach ($i in (Get-TkItems $Opt['all'])) {
            $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
            if ("$($ik)" -cne "$(Get-TkVal 'NS')") {
                if ((Test-TkOk @('h', 'status', "$($iv)", "--namespace=$($ik)"))) {
                    $Opt['yes'] = "$($Opt['wasyes'])"
                    Invoke-TkHelmUninstall @("$($iv)", "$($ik)")
                    $Opt['yes'] = 'true'
                } else {
                    Invoke-TkNote @("Release $($iv) is already gone from namespace $($ik).")
                }
                Invoke-TkInventoryForget @("$($Opt['demo'])", "$($ik)", "$($iv)")
            }
        }
    } else {
        foreach ($i in (Get-TkItems $Opt['all'])) {
            $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
            if ("$($ik)" -cne "$(Get-TkVal 'NS')") {
                Invoke-TkNote @("Kept (shared platform, installed by this demonstration): release $($iv) in namespace $($ik). Remove it with --include-platform or its own uninstall script.")
            }
        }
    }
    if ($Opt['delete-namespace']) {
        $Opt['nsown'] = Get-TkValueTry @('ctpl', '{{with .metadata.labels}}{{index . "app.kubernetes.io/managed-by"}}{{end}}', 'namespace', "$(Get-TkVal 'NS')")
        if ("$($Opt['nsown'])" -ceq 'k8s-platform-toolkit') {
            Invoke-TkCmutate @("Delete namespace $(Get-TkVal 'NS')", 'delete', 'namespace', "$(Get-TkVal 'NS')", '--wait=false')
        } else {
            Invoke-TkWarn @("Namespace $(Get-TkVal 'NS') does not carry the toolkit's label, so it is NOT deleted. Delete it yourself if you are sure (delete-namespace).")
        }
    }
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Kept on purpose: Secrets and PersistentVolumeClaims in namespace $(Get-TkVal 'NS') (your data). List them with get-secrets and get-persistent-volume-claims.")
        Invoke-TkNote @('Local files: hosts entries (cleanup-demo-hosts), ./certificates, ./secrets and ./backups are yours to remove.')
    }
}

Start-Tk { Invoke-Main }
