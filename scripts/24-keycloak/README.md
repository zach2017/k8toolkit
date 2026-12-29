# 24-keycloak - Keycloak (installation and operation)

Install and operate Keycloak, the identity provider of the platform, with
the toolkit's Helm chart (helm/keycloak: the official Keycloak image, a
StatefulSet, PostgreSQL as database).

Two addresses, one issuer. Browsers reach Keycloak through the Istio gateway
at https://keycloak.demo.local; workloads inside the cluster reach it at
http://keycloak.identity.svc.cluster.local:8080. Tokens must name ONE issuer,
the public address, whoever asks. The chart therefore sets the public
hostname as a full URL and lets back-channel addresses follow the request
(hostname.backchannelDynamic). check-keycloak-issuer verifies this.

Order of installation:
  1. install-postgresql (or an external database)   4. install-keycloak
  2. create-postgresql-secret                        5. get-keycloak-status, check-keycloak-discovery
  3. create-keycloak-admin-secret                    6. install-keycloak-realm (category 25)

Administration scripts never see the administrator password: they run a
small helper INSIDE the Keycloak pod (kc-admin.sh), which signs in with the
Secret mounted there. You need the right to "exec" into the Keycloak pod.

Port-forwarding (port-forward-keycloak) is for looking, not for signing in:
Keycloak keeps announcing its public hostname, so redirects leave localhost.
For a purely local set-up use mode development with hostname https://localhost:8443.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `check-keycloak-prerequisites` | Check that everything Keycloak needs is in place before installing it (Secrets, database, namespace, gateway). | No | `./check-keycloak-prerequisites.sh --namespace demo` |
| `create-keycloak-admin-secret` | Create the Secret with Keycloak's first administrator (user name and a generated or given password). | Yes | `./create-keycloak-admin-secret.sh --dry-run` |
| `install-keycloak` | Install Keycloak with the toolkit's Helm chart (or upgrade it when it is already installed). | Yes | `./install-keycloak.sh --dry-run` |
| `upgrade-keycloak` | Upgrade Keycloak to the pinned (or given) chart and image version, keeping the settings in use. | Yes | `./upgrade-keycloak.sh --dry-run` |
| `get-keycloak-status` | Show a one-page status of Keycloak - workload, pods, version, addresses and health. | No | `./get-keycloak-status.sh --namespace demo` |
| `get-keycloak-version` | Show the Keycloak version - the image of the workload and what the running server reports. | No | `./get-keycloak-version.sh --namespace demo` |
| `get-keycloak-pods` | List the Keycloak pods with phase, readiness, restarts, node and age. | No | `./get-keycloak-pods.sh ` |
| `get-keycloak-service` | List the Keycloak Services with type, ports and the pod addresses behind them. | No | `./get-keycloak-service.sh --namespace demo` |
| `get-keycloak-errors` | Collect signs of trouble in Keycloak - unready pods, restarts, warning events and known error patterns in the log. | No | `./get-keycloak-errors.sh --namespace demo` |
| `check-keycloak-admin-access` | Check that the administration helper inside the Keycloak pod can sign in with the administrator Secret. | No | `./check-keycloak-admin-access.sh --namespace demo` |
| `check-keycloak-database` | Check Keycloak's database connection - Secret, address, reachability from the pod and Keycloak's own health check. | No | `./check-keycloak-database.sh ` |
| `check-keycloak-hostname` | Check that Keycloak's configured hostname matches the profile and that it is an https address. | No | `./check-keycloak-hostname.sh --namespace demo` |
| `check-keycloak-issuer` | Check that a realm's issuer is the public https address, also when Keycloak is asked from inside the cluster. | No | `./check-keycloak-issuer.sh ` |
| `check-keycloak-discovery` | Check that a realm's OpenID Connect discovery document is served and complete. | No | `./check-keycloak-discovery.sh ` |
| `check-keycloak-jwks` | Check that a realm publishes its token-signing keys and that workloads inside the cluster can download them. | No | `./check-keycloak-jwks.sh ` |
| `check-keycloak-https` | Check the public HTTPS address of Keycloak from this computer - certificate trust, host name and an answer from the realm. | No | `./check-keycloak-https.sh --cacert ./certificates/ca.crt` |
| `port-forward-keycloak` | Forward a local port to Keycloak's HTTP port for a quick look without the gateway (not for signing in). | No | `./port-forward-keycloak.sh ` |
| `restart-keycloak` | Restart the Keycloak pods one after another (a rolling restart). | Yes | `./restart-keycloak.sh --dry-run` |
| `scale-keycloak` | Change the number of Keycloak pods. | Yes | `./scale-keycloak.sh --replicas 2 --dry-run` |
| `backup-keycloak` | Back up Keycloak - a dump of its database and an export of the realm configuration (without secrets). | No | `./backup-keycloak.sh ` |
| `restore-keycloak` | Restore Keycloak's database from a dump made by backup-keycloak, then restart Keycloak. | Yes (asks first) | `./restore-keycloak.sh --backup-file ./backups/keycloak/keycloak-20261228T101500Z.dump` |
| `uninstall-keycloak` | Remove the Keycloak release. The database, its data and the Secrets are kept. | Yes (asks first) | `./uninstall-keycloak.sh --dry-run` |
| `get-keycloak-metrics` | Show Keycloak's Prometheus metrics, asked inside the pod (optionally only lines that match a pattern). | No | `./get-keycloak-metrics.sh ` |
| `get-keycloak-health` | Show Keycloak's readiness health check (including the database connection), asked inside the pod. | No | `./get-keycloak-health.sh ` |
| `get-keycloak-readiness` | Show whether Keycloak has finished starting (the startup health check), asked inside the pod. | No | `./get-keycloak-readiness.sh ` |

More: [docs/19-Keycloak-Installation.md](../../docs/19-Keycloak-Installation.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://www.keycloak.org/server/configuration-production>
- <https://www.keycloak.org/server/hostname>
- <https://www.keycloak.org/server/reverseproxy>
- <https://www.keycloak.org/observability/health>
