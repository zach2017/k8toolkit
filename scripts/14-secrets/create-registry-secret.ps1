# =============================================================================
# create-registry-secret.ps1 - Create or update an image pull Secret for a private container registry, without exposing the password.
#
# Category  : 14-secrets (Secrets)
# Operation : CHANGE (modifies resources)
# Help      : .\create-registry-secret.ps1 --help   (or create-registry-secret.bat /?)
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
  create-registry-secret  (version 1.0.0, category 14-secrets)

PURPOSE
  Create or update an image pull Secret for a private container registry,
  without exposing the password.

SIMPLE EXPLANATION
  A registry is like the central warehouse where the sealed boxes (images)
  are kept until a store orders them. This script creates new registries
  from the options you give it.

WHEN TO USE
  - You need a new registry.

USAGE
  Linux/macOS   ./create-registry-secret.sh --name VALUE --server VALUE --username VALUE [OPTIONS]
  Windows       create-registry-secret.bat --name VALUE --server VALUE --username VALUE [OPTIONS]
  PowerShell    .\create-registry-secret.ps1 --name VALUE --server VALUE --username VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Secret name
  --server VALUE        Registry host, for example myregistry.azurecr.io
  --username VALUE      Registry user name

OPTIONAL ARGUMENTS
  --password-file VALUE File that holds the password or access token
                        (default: hidden prompt)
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
    ./create-registry-secret.sh --namespace demo --name registry-credentials --server myregistry.azurecr.io --username demo-pull --password-file ./secrets/registry-password.txt
    ./create-registry-secret.sh --namespace demo --name registry-credentials --server myregistry.azurecr.io --username demo-pull
  Windows
    create-registry-secret.bat --namespace demo --name registry-credentials --server myregistry.azurecr.io --username demo-pull --password-file .\secrets/registry-password.txt
    create-registry-secret.bat --namespace demo --name registry-credentials --server myregistry.azurecr.io --username demo-pull

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl create secret generic <name> --type=kubernetes.io/dockerconfigjson
  --from-file=.dockerconfigjson=<tmp>/dockerconfig.json --dry-run=client -o yaml | kubectl apply -f
  -

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The usual 'kubectl create secret docker-registry --docker-password=...'
  puts the password on the command line, where other users can see it in the
  process list. This script builds the credential file privately instead.
  Without --password-file you are prompted and the input is hidden. In CI
  use a file created from the pipeline's secret store.
  On AKS prefer attaching the registry to the cluster
  (check-aks-acr-integration): then no pull Secret is needed at all.
  Base64 is an encoding, not encryption: anyone allowed to read the Secret
  can decode it. Limit access with RBAC (check-user-permission) and prefer
  an external secret manager for production (install-external-secrets,
  install-keyvault-csi-provider).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch secret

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
  check-registry-access, check-aks-acr-integration, diagnose-image-pull,
  create-deployment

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
Initialize-Tk @{ Name = 'create-registry-secret'; Purpose = 'Create or update an image pull Secret for a private container registry, without exposing the password.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Secret name'
Add-TkArg 'server' 'value' '' 'host' 1 'Registry host, for example myregistry.azurecr.io'
Add-TkArg 'username' 'value' '' 'str' 1 'Registry user name'
Add-TkArg 'password-file' 'value' '' 'file' 0 'File that holds the password or access token (default: hidden prompt)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkDockerconfigFile @("$(Get-TkVal 'TMP')/dockerconfig.json", "$($Opt['server'])", "$($Opt['username'])")
    Invoke-TkEnsure @("Create or update registry secret/$($Opt['name']) for $($Opt['server']) (password hidden)", 'secret', 'generic', "$($Opt['name'])", '--type=kubernetes.io/dockerconfigjson', "--from-file=.dockerconfigjson=$(Get-TkVal 'TMP')/dockerconfig.json")
    Invoke-TkNote @("Use it in a pod with imagePullSecrets, or with create-deployment --image-pull-secret $($Opt['name']).")
}

Start-Tk { Invoke-Main }
