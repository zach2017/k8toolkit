# 15-rbac - Kubernetes RBAC

Inspect and create ServiceAccounts, Roles, ClusterRoles and their bindings,
and answer the question "may this user or service account do that?".
Kubernetes RBAC controls access to the Kubernetes API only. Application
roles (who may use which feature of the demo applications) live in Keycloak,
and workload-to-workload rules live in Istio AuthorizationPolicies.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `get-service-accounts` | List ServiceAccounts with their image pull secrets and token automount setting. | No | `./get-service-accounts.sh --namespace demo` |
| `create-service-account` | Create or update a ServiceAccount. | Yes | `./create-service-account.sh --namespace demo --name grocery-api --no-automount` |
| `get-roles` | List Roles of a namespace, or show the rules of one Role. | No | `./get-roles.sh --namespace demo` |
| `get-cluster-roles` | List ClusterRoles (without the built-in 'system:' roles by default), or show the rules of one. | No | `./get-cluster-roles.sh ` |
| `get-role-bindings` | List RoleBindings with the role they grant and the users, groups and service accounts that receive it. | No | `./get-role-bindings.sh --namespace demo` |
| `get-cluster-role-bindings` | List ClusterRoleBindings (without the built-in 'system:' bindings by default) and their subjects. | No | `./get-cluster-role-bindings.sh ` |
| `create-role` | Create or update a Role that allows chosen verbs on chosen resources in one namespace. | Yes | `./create-role.sh --namespace demo --name pod-reader --verb get --verb list --verb watch --resource pods --resource pods/log` |
| `create-role-binding` | Give a Role (or a ClusterRole, limited to one namespace) to users, groups or service accounts. | Yes | `./create-role-binding.sh --namespace demo --name jane-read-only --role tk-read-only-developer --user jane@example.com` |
| `create-cluster-role` | Create or update a ClusterRole (cluster-wide job description). | Yes | `./create-cluster-role.sh --name node-viewer --verb get --verb list --verb watch --resource nodes` |
| `create-cluster-role-binding` | Give a ClusterRole to users, groups or service accounts for the WHOLE cluster. | Yes (asks first) | `./create-cluster-role-binding.sh --name monitoring-reader --cluster-role tk-monitoring-reader --service-account monitoring:prometheus` |
| `apply-rbac-persona` | Install one of the toolkit's ready-made least-privilege Roles into a namespace. | Yes | `./apply-rbac-persona.sh --namespace demo --persona read-only-developer` |
| `check-user-permission` | Ask the cluster whether a user (optionally with groups) may perform one action. | No | `./check-user-permission.sh --namespace demo --user jane@example.com --verb get --resource pods` |
| `check-service-account-permission` | Ask the cluster whether a service account may perform one action. | No | `./check-service-account-permission.sh --namespace demo --service-account grocery-api --verb get --resource secrets` |
| `check-current-user` | Show who the cluster thinks you are and what you may do. | No | `./check-current-user.sh --namespace demo` |
| `get-effective-permissions` | List everything you (or an impersonated user or service account) may do in a namespace. | No | `./get-effective-permissions.sh --namespace demo` |

More: [docs/32-Security-Best-Practices.md](../../docs/32-Security-Best-Practices.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kubernetes.io/docs/reference/access-authn-authz/rbac/>
- <https://kubernetes.io/docs/reference/access-authn-authz/authorization/>
- <https://kubernetes.io/docs/concepts/security/rbac-good-practices/>
