# =============================================================================
# create-java-keystore.ps1 - Create a PKCS12 key store: a private key with its certificate chain, for a Java application's OWN identity.
#
# Category  : 23-mtls (Mutual TLS (Istio-managed and Java-managed))
# Operation : CHANGE (modifies resources)
# Help      : .\create-java-keystore.ps1 --help   (or create-java-keystore.bat /?)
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
  create-java-keystore  (version 1.0.0, category 23-mtls)

PURPOSE
  Create a PKCS12 key store: a private key with its certificate chain, for a
  Java application's OWN identity.

SIMPLE EXPLANATION
  A key store is the wallet in which a Java application keeps its own ID
  card AND the secret that proves the card is its own. Losing the wallet
  means someone else can pretend to be the application.

WHEN TO USE
  - You need a new mTLS setting.

USAGE
  Linux/macOS   ./create-java-keystore.sh --cert-file VALUE --key-file VALUE --ca-file VALUE --store-file VALUE [OPTIONS]
  Windows       create-java-keystore.bat --cert-file VALUE --key-file VALUE --ca-file VALUE --store-file VALUE [OPTIONS]
  PowerShell    .\create-java-keystore.ps1 --cert-file VALUE --key-file VALUE --ca-file VALUE --store-file VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --cert-file VALUE     Certificate file (PEM); use the full chain
  --key-file VALUE      Private key file (PEM)
  --ca-file VALUE       CA certificate file (PEM)
  --store-file VALUE    Store file to write (.p12)

OPTIONAL ARGUMENTS
  --alias VALUE         Name of the entry inside the store [default: tls]
  --password-file VALUE File that holds the store password (first line);
                        without it you are asked at a hidden prompt
  --force               Overwrite an existing file
  --dry-run             Preview the change without applying it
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
    ./create-java-keystore.sh --cert-file ./certificates/java-mtls/server.crt --key-file ./certificates/java-mtls/server.key --ca-file ./certificates/java-mtls/ca.crt --store-file ./certificates/java-mtls/server.p12 --password-file ./secrets/store-password.txt --dry-run
    ./create-java-keystore.sh --cert-file ./certificates/java-mtls/server.crt --key-file ./certificates/java-mtls/server.key --ca-file ./certificates/java-mtls/ca.crt --store-file ./certificates/java-mtls/server.p12 --password-file ./secrets/store-password.txt
  Windows
    create-java-keystore.bat --cert-file .\certificates/java-mtls/server.crt --key-file .\certificates/java-mtls/server.key --ca-file .\certificates/java-mtls/ca.crt --store-file .\certificates/java-mtls/server.p12 --password-file .\secrets/store-password.txt --dry-run
    create-java-keystore.bat --cert-file .\certificates/java-mtls/server.crt --key-file .\certificates/java-mtls/server.key --ca-file .\certificates/java-mtls/ca.crt --store-file .\certificates/java-mtls/server.p12 --password-file .\secrets/store-password.txt

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Spring Boot: server.ssl.key-store=file:/path/server.p12,
  server.ssl.key-store-type=PKCS12, and the password from an environment
  variable fed by a Secret - never in application.yml.
  The store password is read from --password-file or a hidden prompt, and is
  handed to the tool through a private file - never on a command line.
  The toolkit's own Java applications read PEM files (Spring Boot SSL
  bundles) and need no stores; these scripts are for applications that
  expect PKCS12.
  The private key file is written with owner-only permissions. Never commit
  it, never send it, never put it into a ConfigMap. The project's .gitignore
  excludes the certificates folder.

REQUIRED DEPENDENCIES
  openssl

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): openssl not found on PATH.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  create-server-certificate, create-client-certificate, create-demo-ca,
  configure-java-mtls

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
Initialize-Tk @{ Name = 'create-java-keystore'; Purpose = 'Create a PKCS12 key store: a private key with its certificate chain, for a Java application''s OWN identity.'; Deps = 'openssl' } $TkHelp
Add-TkArg 'cert-file' 'value' '' 'file' 1 'Certificate file (PEM); use the full chain'
Add-TkArg 'key-file' 'value' '' 'file' 1 'Private key file (PEM)'
Add-TkArg 'ca-file' 'value' '' 'file' 1 'CA certificate file (PEM)'
Add-TkArg 'alias' 'value' 'tls' 'name' 0 'Name of the entry inside the store'
Add-TkArg 'store-file' 'value' '' 'path' 1 'Store file to write (.p12)'
Add-TkArg 'password-file' 'value' '' 'file' 0 'File that holds the store password (first line); without it you are asked at a hidden prompt'
Add-TkArg 'force' 'flag' '' '' 0 'Overwrite an existing file'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkP12Keystore @("$($Opt['store-file'])", "$($Opt['cert-file'])", "$($Opt['key-file'])", "$($Opt['ca-file'])", "$($Opt['alias'])", "$($Opt['password-file'])")
}

Start-Tk { Invoke-Main }
