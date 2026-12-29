# =============================================================================
# create-secret-from-env.ps1 - Create or update a Secret from an env file or from environment variables, so values never appear on the command line.
#
# Category  : 14-secrets (Secrets)
# Operation : CHANGE (modifies resources)
# Help      : .\create-secret-from-env.ps1 --help   (or create-secret-from-env.bat /?)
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
  create-secret-from-env  (version 1.0.0, category 14-secrets)

PURPOSE
  Create or update a Secret from an env file or from environment variables,
  so values never appear on the command line.

SIMPLE EXPLANATION
  A Secret is like the safe in the back office: it holds keys and codes. In
  Kubernetes the contents are only encoded (base64), not encrypted, so treat
  access to it like access to the safe. This script creates new Secrets from
  the options you give it.

WHEN TO USE
  - You need a new Secret.

USAGE
  Linux/macOS   ./create-secret-from-env.sh --name VALUE [OPTIONS]
  Windows       create-secret-from-env.bat --name VALUE [OPTIONS]
  PowerShell    .\create-secret-from-env.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Secret name

OPTIONAL ARGUMENTS
  --env-file VALUE      File with KEY=VALUE lines; each line becomes one key
  --variable VALUE      Store the value of an environment variable:
                        KEY=VARIABLE_NAME (repeatable)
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
    ./create-secret-from-env.sh --namespace demo --name demo-credentials --env-file ./secrets/demo.env
    ./create-secret-from-env.sh --namespace demo --name demo-credentials --variable password=DEMO_PASSWORD --variable username=DEMO_USERNAME
    ./create-secret-from-env.sh --namespace demo --name demo-credentials --env-file ./secrets/demo.env --dry-run
  Windows
    create-secret-from-env.bat --namespace demo --name demo-credentials --env-file .\secrets/demo.env
    create-secret-from-env.bat --namespace demo --name demo-credentials --variable password=DEMO_PASSWORD --variable username=DEMO_USERNAME
    create-secret-from-env.bat --namespace demo --name demo-credentials --env-file .\secrets/demo.env --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl create secret generic <name> --from-env-file=<tmp>/secret.env --dry-run=client -o yaml |
  kubectl apply -f -

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  --variable password=DEMO_PASSWORD stores the content of the environment
  variable DEMO_PASSWORD under the key 'password'. Set the variable in your
  shell or CI secret store first; its value is read inside the script and
  never passed as an argument.
  Lines starting with # in the env file are ignored. Values cannot span
  several lines; use create-secret-from-file for certificates and keys.
  The values are copied to a private temporary file that is deleted when the
  script ends.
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
  create-secret-from-file, rotate-secret, check-secret-exists,
  create-keycloak-admin-secret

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
Initialize-Tk @{ Name = 'create-secret-from-env'; Purpose = 'Create or update a Secret from an env file or from environment variables, so values never appear on the command line.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Secret name'
Add-TkArg 'env-file' 'value' '' 'file' 0 'File with KEY=VALUE lines; each line becomes one key'
Add-TkArg 'variable' 'multi' '' 'kv' 0 'Store the value of an environment variable: KEY=VARIABLE_NAME (repeatable)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkSecretEnvFile @("$(Get-TkVal 'TMP')/secret.env")
    Invoke-TkEnsure @("Create or update secret/$($Opt['name']) (values hidden)", 'secret', 'generic', "$($Opt['name'])", "--from-env-file=$(Get-TkVal 'TMP')/secret.env")
}

Start-Tk { Invoke-Main }
