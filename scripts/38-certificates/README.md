# 38-certificates - Certificates and cert-manager

Manage TLS certificates: issue them with cert-manager, bring your own, check
chains and expiry, and renew.

The ideas:
  certificate   an ID card for a server: "I am shop.demo.local", signed by
                an authority.
  CA            the authority that signs ID cards. Browsers and applications
                trust a certificate only if they trust its CA.
  chain         server certificate -> (intermediate CA) -> root CA. A server
                must present its certificate AND the intermediates.
  SAN           subject alternative names: the list of DNS names (and IP
                addresses) the certificate is valid for. The name in the
                address bar must be on this list.
  rotation      replacing a certificate before it expires, ideally with a
                new private key.

Which CA?
  - Demonstration: a CA you create yourself (create-demo-ca, or
    create-ca-issuer --generate-ca). Browsers show a warning until you
    import that CA - which you should only do on test machines.
  - Company-internal: your organisation's CA. Trusted on managed computers,
    unknown outside.
  - Public (for example Let's Encrypt through cert-manager's ACME issuer):
    trusted everywhere, but only for real, publicly resolvable DNS names.

The project never ships private keys. Every key is created on your
computer or inside your cluster.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `install-cert-manager` | Install cert-manager with its official Helm chart (including its CRDs). | Yes | `./install-cert-manager.sh --dry-run` |
| `uninstall-cert-manager` | Remove cert-manager. Issued certificates keep working until they expire, but nothing renews them any more. | Yes (asks first) | `./uninstall-cert-manager.sh --dry-run` |
| `get-cert-manager-status` | Show the state of cert-manager - its three components, CRDs, issuers and certificates that are not ready. | No | `./get-cert-manager-status.sh ` |
| `get-certificates` | List cert-manager Certificates with readiness, Secret, issuer, expiry and planned renewal. | No | `./get-certificates.sh --namespace istio-ingress` |
| `describe-certificate` | Show one Certificate in detail - specification, conditions, events and its recent requests. | No | `./describe-certificate.sh --namespace istio-ingress --name demo-gateway` |
| `get-certificate-requests` | List CertificateRequests - one per attempt to issue or renew a certificate - with approval and result. | No | `./get-certificate-requests.sh --namespace istio-ingress` |
| `create-self-signed-issuer` | Create a self-signed issuer - certificates that sign themselves, for bootstrapping a CA or quick tests. | Yes | `./create-self-signed-issuer.sh --namespace demo --dry-run` |
| `create-ca-issuer` | Create a CA issuer - cert-manager signs certificates with a CA whose certificate and key are in a Secret. | Yes | `./create-ca-issuer.sh --namespace demo --name demo-ca --generate-ca --dry-run` |
| `create-certificate` | Ask cert-manager for a certificate - creates a Certificate object; the result lands in a TLS Secret and is renewed automatically. | Yes | `./create-certificate.sh --namespace demo --name shop --dns-name shop.demo.local --issuer demo-ca --dry-run` |
| `create-gateway-certificate` | Ask cert-manager for the Istio gateway's certificate - a Certificate in the gateway's namespace whose Secret the Gateway resource names as credentialName. | Yes | `./create-gateway-certificate.sh --host shop.demo.local --host keycloak.demo.local --issuer platform-ca --dry-run` |
| `create-gateway-tls-secret` | Create or update the Istio gateway's TLS Secret from certificate and key files you already have (no cert-manager needed). | Yes | `./create-gateway-tls-secret.sh --cert-file ./certificates/gateway-fullchain.crt --key-file ./certificates/gateway.key --dry-run` |
| `check-certificate-chain` | Check the certificate in a TLS Secret - readable, chain complete up to its CA, valid for a host name, and not about to expire. | No | `./check-certificate-chain.sh --namespace istio-ingress --secret demo-tls --host shop.demo.local` |
| `check-keycloak-certificate` | Check that the gateway's certificate covers Keycloak's public host name and is valid. | No | `./check-keycloak-certificate.sh ` |
| `check-certificate-expiration` | Check every TLS certificate of a namespace for expiry - TLS Secrets and cert-manager Certificates. | No | `./check-certificate-expiration.sh --namespace istio-ingress` |
| `validate-tls-endpoint` | Connect to a TLS address, look at the certificate it presents and check name, expiry and trust. | No | `./validate-tls-endpoint.sh --host shop.demo.local --port 443 --address 127.0.0.1 --ca-file ./certificates/ca.crt` |
| `get-issuers` | List Issuers - certificate authorities that work in ONE namespace - with type and readiness. | No | `./get-issuers.sh --namespace demo` |
| `get-cluster-issuers` | List ClusterIssuers - certificate authorities that every namespace can use - with type and readiness. | No | `./get-cluster-issuers.sh ` |
| `renew-certificate` | Ask cert-manager to issue a Certificate again now, without waiting for its renewal time. | Yes | `./renew-certificate.sh --namespace istio-ingress --name demo-gateway --dry-run` |
| `rotate-certificate` | Replace a Certificate AND its private key now - sets the key rotation policy to Always, then asks cert-manager to issue again. | Yes | `./rotate-certificate.sh --namespace istio-ingress --name demo-gateway --dry-run` |

More: [docs/30-Certificate-Management.md](../../docs/30-Certificate-Management.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://cert-manager.io/docs/>
- <https://cert-manager.io/docs/usage/certificate/>
- <https://cert-manager.io/docs/configuration/ca/>
- <https://istio.io/latest/docs/tasks/traffic-management/ingress/secure-ingress/>
