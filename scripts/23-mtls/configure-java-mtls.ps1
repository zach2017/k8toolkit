# =============================================================================
# configure-java-mtls.ps1 - Store the Java mTLS demonstration certificates as Kubernetes Secrets for java-mtls-server and java-mtls-client.
#
# Category  : 23-mtls (Mutual TLS (Istio-managed and Java-managed))
# Operation : CHANGE (modifies resources)
# Help      : .\configure-java-mtls.ps1 --help   (or configure-java-mtls.bat /?)
#
# Generated from registry/23-mtls.yaml by tools/generate.py.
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
  configure-java-mtls  (version 1.0.0, category 23-mtls)

PURPOSE
  Store the Java mTLS demonstration certificates as Kubernetes Secrets for
  java-mtls-server and java-mtls-client.

SIMPLE EXPLANATION
  Java mTLS is two guards who check each other's ID cards themselves instead
  of leaving it to the hallway security. Each guard needs his own card
  (certificate and key) and a copy of the office stamp (the CA certificate)
  to check the other's card.

WHEN TO USE
  - After installing a component.
  - When wiring two components together.

USAGE
  Linux/macOS   ./configure-java-mtls.sh [OPTIONS]
  Windows       configure-java-mtls.bat [OPTIONS]
  PowerShell    .\configure-java-mtls.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --cert-dir VALUE      Folder with ca.crt, server.key,
                        server-fullchain.crt, client.key and
                        client-fullchain.crt [default:
                        ./certificates/java-mtls]
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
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
    ./configure-java-mtls.sh --namespace demo --dry-run
    ./configure-java-mtls.sh --namespace demo --cert-dir ./certificates/java-mtls
  Windows
    configure-java-mtls.bat --namespace demo --dry-run
    configure-java-mtls.bat --namespace demo --cert-dir .\certificates/java-mtls

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl create secret generic java-mtls-server-tls --type=kubernetes.io/tls
  --from-file=tls.crt=<cert-dir>/server-fullchain.crt --from-file=tls.key=<cert-dir>/server.key
  --from-file=ca.crt=<cert-dir>/ca.crt --dry-run=client -o yaml | kubectl apply -f -
  kubectl create secret generic java-mtls-client-tls --type=kubernetes.io/tls
  --from-file=tls.crt=<cert-dir>/client-fullchain.crt --from-file=tls.key=<cert-dir>/client.key
  --from-file=ca.crt=<cert-dir>/ca.crt --dry-run=client -o yaml | kubectl apply -f -

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Server Secret: its certificate (with the server names as SANs), its key,
  and the CA it accepts CLIENT certificates from. Client Secret: its
  certificate, its key, and the CA it trusts the SERVER with.
  The Java applications use PEM files directly. PKCS12 stores
  (create-java-keystore, create-java-truststore) are the alternative for
  applications that expect them.
  Inside the mesh give port 8443 of java-mtls-server a port-level exception
  (enable-workload-mtls --port-mode 8443=DISABLE): otherwise the traffic is
  encrypted twice and the sidecar still cannot read it.
  The private key file is written with owner-only permissions. Never commit
  it, never send it, never put it into a ConfigMap. The project's .gitignore
  excludes the certificates folder.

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

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  create-demo-ca, create-server-certificate, create-client-certificate,
  deploy-java-mtls-server, deploy-java-mtls-client, test-invalid-certificate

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
  docs/18-mTLS-Explained.md
  https://istio.io/latest/docs/concepts/security/#mutual-tls-authentication
  https://istio.io/latest/docs/reference/config/security/peer_authentication/
  https://istio.io/latest/docs/tasks/security/authentication/mtls-migration/
  https://docs.spring.io/spring-boot/reference/features/ssl.html
============================================================
'@
Initialize-Tk @{ Name = 'configure-java-mtls'; Purpose = 'Store the Java mTLS demonstration certificates as Kubernetes Secrets for java-mtls-server and java-mtls-client.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'cert-dir' 'value' './certificates/java-mtls' 'dir' 0 'Folder with ca.crt, server.key, server-fullchain.crt, client.key and client-fullchain.crt'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not (Test-TkOk @('fn', 'tk_path_exists', "$($Opt['cert-dir'])/server.key"))) {
        Invoke-TkFail @('6', "No server key in $($Opt['cert-dir']). Create the files first: create-demo-ca, create-server-certificate --name server, create-client-certificate --name client (all with --output-dir $($Opt['cert-dir'])).")
    }
    if (-not (Test-TkOk @('fn', 'tk_path_exists', "$($Opt['cert-dir'])/client.key"))) {
        Invoke-TkFail @('6', "No client key in $($Opt['cert-dir']). Run create-client-certificate --name client --output-dir $($Opt['cert-dir']) --ca-dir $($Opt['cert-dir']).")
    }
    Invoke-TkEnsure @('Secret java-mtls-server-tls', 'secret', 'generic', 'java-mtls-server-tls', '--type=kubernetes.io/tls', "--from-file=tls.crt=$($Opt['cert-dir'])/server-fullchain.crt", "--from-file=tls.key=$($Opt['cert-dir'])/server.key", "--from-file=ca.crt=$($Opt['cert-dir'])/ca.crt")
    Invoke-TkEnsure @('Secret java-mtls-client-tls', 'secret', 'generic', 'java-mtls-client-tls', '--type=kubernetes.io/tls', "--from-file=tls.crt=$($Opt['cert-dir'])/client-fullchain.crt", "--from-file=tls.key=$($Opt['cert-dir'])/client.key", "--from-file=ca.crt=$($Opt['cert-dir'])/ca.crt")
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Next: deploy-java-mtls-server and deploy-java-mtls-client. The applications read the PEM files through Spring Boot SSL bundles (see docs/25-Java-mTLS.md).')
        Invoke-TkNote @('After replacing certificates, restart both deployments: Spring Boot reads them at start.')
    }
}

Start-Tk { Invoke-Main }
