# 26-keycloak-clients - Keycloak clients, scopes and mappers

A "client" is an application that Keycloak knows: it may send users to the
sign-in page, or ask for tokens itself. The demonstration uses four:

  java-web-client      Authorization Code with PKCE   a web application that signs users in
  java-api-server      OAuth 2.0 resource server      an API that only CHECKS tokens
  java-service-client  Client Credentials             a service that signs in as itself
  java-admin           Authorization Code with PKCE   the administration application

Rules these scripts keep:
  - the password grant ("direct access grants") and the implicit flow stay off;
  - redirect URIs must be exact - wildcards are refused;
  - a client secret lives in a Kubernetes Secret (NAME-oidc, key client-secret).
    Keycloak is told the value from there; it is never printed, never passed
    as an argument, and never invented by Keycloak behind your back.

Every script runs the helper kc-admin.sh inside the Keycloak pod.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `create-keycloak-client-secret` | Generate a client secret and store it as a Kubernetes Secret in the Keycloak namespace and in the application's namespace. | Yes | `./create-keycloak-client-secret.sh --client java-web-client --dry-run` |
| `sync-keycloak-client-secret` | Tell Keycloak the client secret that is stored in the Kubernetes Secret (repair a mismatch without creating a new value). | Yes | `./sync-keycloak-client-secret.sh --client java-web-client --dry-run` |
| `rotate-keycloak-client-secret` | Replace a client's secret with a new random value - in the Kubernetes Secrets and in Keycloak together. | Yes | `./rotate-keycloak-client-secret.sh --client java-web-client --dry-run` |
| `list-keycloak-clients` | List the clients of a realm with the sign-in flows they may use. | No | `./list-keycloak-clients.sh ` |
| `describe-keycloak-client` | Show one client in detail - flows, redirect URIs, web origins and mappers (never the secret). | No | `./describe-keycloak-client.sh --client java-web-client` |
| `create-keycloak-client` | Create a client of one of four safe types - web (code flow with PKCE), service (client credentials), api (resource server) or public (browser app with PKCE). | Yes | `./create-keycloak-client.sh --client shop-web --type web --redirect-uri https://shop.demo.local/login/oauth2/code/keycloak --web-origin https://shop.demo.local --dry-run` |
| `update-keycloak-client` | Change simple settings of a client, given as NAME=VALUE pairs. | Yes | `./update-keycloak-client.sh --client java-web-client --set enabled=false --dry-run` |
| `configure-keycloak-redirect-uri` | Replace the redirect URIs (and optionally web origins and root URL) of a client. | Yes | `./configure-keycloak-redirect-uri.sh --client java-web-client --redirect-uri https://app.demo.local/login/oauth2/code/keycloak --web-origin https://app.demo.local --dry-run` |
| `create-keycloak-client-scope` | Create a client scope - a named bundle of claims that clients can request. | Yes | `./create-keycloak-client-scope.sh --scope orders.read --description 'Read access to orders' --dry-run` |
| `create-keycloak-protocol-mapper` | Add a protocol mapper to a client - a rule that writes a claim into its tokens (audience, realm roles or groups). | Yes | `./create-keycloak-protocol-mapper.sh --client java-web-client --type audience --audience java-api-server --dry-run` |
| `configure-keycloak-audience` | Make a client's tokens name an API as their audience (adds an audience mapper). | Yes | `./configure-keycloak-audience.sh --client java-web-client --audience java-api-server --dry-run` |

More: [docs/20-Keycloak-Realm-Configuration.md](../../docs/20-Keycloak-Realm-Configuration.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://www.keycloak.org/docs/latest/server_admin/#assembly-managing-clients_server_administration_guide>
- <https://www.keycloak.org/docs/latest/server_admin/#_protocol-mappers>
- <https://datatracker.ietf.org/doc/html/rfc7636>
- <https://datatracker.ietf.org/doc/html/rfc9700>
