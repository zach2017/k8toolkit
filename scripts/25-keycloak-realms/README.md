# 25-keycloak-realms - Keycloak realms, roles and groups

Configure Keycloak realms - separately from the Keycloak installation.

The demonstration realm (demorealm, "Kubernetes Security Demo") is managed
by its own Helm chart, helm/keycloak-realm. The chart runs a Kubernetes Job
that talks to Keycloak's administration interface with the supported admin
CLI. The Job waits for Keycloak, signs in with the administrator Secret,
creates what is missing and leaves everything else alone:
  - existing users keep their passwords (a password is only set at creation);
  - client secrets come from Kubernetes Secrets and are never regenerated;
  - resources you added by hand are not touched;
  - removing the Helm release does NOT delete the realm.
Why a Job and not "import at startup": a startup import only runs when the
realm does not exist yet, cannot update anything later, and needs the realm
file (with its secrets) inside the Keycloak pod.

The other scripts change single things directly. Every one of them runs the
helper kc-admin.sh inside the Keycloak pod, which signs in with the mounted
administrator Secret - no password travels to or from your computer.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `install-keycloak-realm` | Install the demonstration realm (roles, groups, clients, users, mappers) with the toolkit's Helm chart. | Yes | `./install-keycloak-realm.sh --dry-run` |
| `upgrade-keycloak-realm` | Run the realm configuration again after changing its values (adds what is missing, updates managed clients). | Yes | `./upgrade-keycloak-realm.sh --dry-run` |
| `uninstall-keycloak-realm` | Remove the realm configuration release. The realm itself, its users and clients stay in Keycloak. | Yes (asks first) | `./uninstall-keycloak-realm.sh --dry-run` |
| `validate-keycloak-realm` | Verify that the demonstration realm is complete - roles, groups, clients, users - and free of unsafe settings. | No | `./validate-keycloak-realm.sh ` |
| `list-keycloak-realms` | List the realms of this Keycloak with their state and display name. | No | `./list-keycloak-realms.sh ` |
| `create-keycloak-realm` | Create an empty realm. | Yes | `./create-keycloak-realm.sh --realm shop --display-name 'Shop Demo' --dry-run` |
| `describe-keycloak-realm` | Show the main settings of a realm - sign-in options, token and session lifetimes, security defences. | No | `./describe-keycloak-realm.sh ` |
| `update-keycloak-realm` | Change settings of a realm, given as NAME=VALUE pairs. | Yes | `./update-keycloak-realm.sh --set accessTokenLifespan=300 --set ssoSessionIdleTimeout=1800 --dry-run` |
| `export-keycloak-realm` | Export a realm's configuration to files - settings, clients (without secrets), roles and groups. | No | `./export-keycloak-realm.sh ` |
| `import-keycloak-realm` | Import clients, roles, groups and users from a JSON file into an existing realm (partial import). | Yes | `./import-keycloak-realm.sh --file ./examples/realm/extra-clients.json --dry-run` |
| `delete-keycloak-realm` | Delete a realm with everything in it - users, clients, roles, groups and sessions. | Yes (asks first) | `./delete-keycloak-realm.sh --realm shop --dry-run` |
| `list-keycloak-roles` | List the realm roles. | No | `./list-keycloak-roles.sh ` |
| `create-keycloak-role` | Create a realm role. | Yes | `./create-keycloak-role.sh --role auditor --description 'May read audit reports' --dry-run` |
| `list-keycloak-groups` | List the groups of a realm. | No | `./list-keycloak-groups.sh ` |
| `create-keycloak-group` | Create a group in a realm. | Yes | `./create-keycloak-group.sh --group auditors --dry-run` |
| `assign-keycloak-group-role` | Give realm roles to a group (every member then has them). | Yes | `./assign-keycloak-group-role.sh --group developers --role developer --role user --dry-run` |
| `enable-keycloak-events` | Switch on the storage of sign-in events (and optionally administration events) for a realm. | Yes | `./enable-keycloak-events.sh --dry-run` |
| `get-keycloak-events` | List the latest stored sign-in events of a realm (logins, failed logins, token errors). | No | `./get-keycloak-events.sh ` |

More: [docs/20-Keycloak-Realm-Configuration.md](../../docs/20-Keycloak-Realm-Configuration.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://www.keycloak.org/docs/latest/server_admin/#admin-cli>
- <https://www.keycloak.org/docs/latest/server_admin/#configuring-realms>
- <https://www.keycloak.org/server/importExport>
