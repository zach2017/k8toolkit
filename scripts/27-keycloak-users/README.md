# 27-keycloak-users - Keycloak users, passwords and sessions

Manage the people in a realm. The demonstration has four:

  Username    Group            Roles
  admin       administrators   admin, developer, user
  developer   developers       developer, user
  user1       users            user
  viewer      viewers          viewer

Passwords are never written in this project. create-keycloak-demo-users-secret
GENERATES one per user and stores them in the Kubernetes Secret
keycloak-demo-users; the realm chart gives each user the password when it
creates the user. To sign in as a demonstration user, read that user's
password from the Secret yourself, on purpose (export-demo-user-credentials
writes them to a private local file).

A password reaches Keycloak only from a protected file, a Kubernetes Secret
or a hidden prompt, and only on standard input - never as an argument.
Every script runs the helper kc-admin.sh inside the Keycloak pod.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `create-keycloak-demo-users-secret` | Generate a random password for each demonstration user and store them in a Kubernetes Secret. | Yes | `./create-keycloak-demo-users-secret.sh --dry-run` |
| `export-demo-user-credentials` | Write the demonstration users' passwords from the Kubernetes Secret into a private local file, so that you can sign in. | No | `./export-demo-user-credentials.sh --yes` |
| `list-keycloak-users` | List the users of a realm. | No | `./list-keycloak-users.sh ` |
| `get-keycloak-user` | Show one user - account state, groups and roles. | No | `./get-keycloak-user.sh --username user1` |
| `create-keycloak-user` | Create a user, set the password, and optionally add groups and roles. | Yes | `./create-keycloak-user.sh --username maria --email maria@demo.local --first-name Maria --last-name Meyer --group developers --password-file ./secrets/maria-password.txt --dry-run` |
| `reset-keycloak-password` | Set a new password for a user (from a protected file, a Kubernetes Secret or a hidden prompt). | Yes | `./reset-keycloak-password.sh --username user1 --from-secret keycloak-demo-users --dry-run` |
| `assign-keycloak-user-role` | Give realm roles directly to a user. | Yes | `./assign-keycloak-user-role.sh --username user1 --role developer --dry-run` |
| `assign-keycloak-user-group` | Add a user to groups. | Yes | `./assign-keycloak-user-group.sh --username user1 --group developers --dry-run` |
| `get-keycloak-sessions` | List the active sign-in sessions of a user. | No | `./get-keycloak-sessions.sh --username user1` |
| `logout-keycloak-user` | End every session of a user (single sign-out by an administrator). | Yes | `./logout-keycloak-user.sh --username user1 --dry-run` |
| `disable-keycloak-user` | Block a user's account: no sign-in, no new tokens (the account and its data are kept). | Yes | `./disable-keycloak-user.sh --username user1 --dry-run` |
| `enable-keycloak-user` | Unblock a user's account so that the user can sign in again. | Yes | `./enable-keycloak-user.sh --username user1 --dry-run` |

More: [docs/20-Keycloak-Realm-Configuration.md](../../docs/20-Keycloak-Realm-Configuration.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://www.keycloak.org/docs/latest/server_admin/#assembly-managing-users_server_administration_guide>
- <https://www.keycloak.org/docs/latest/server_admin/#managing-user-sessions>
