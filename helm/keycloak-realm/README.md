# keycloak-realm

Configures one Keycloak realm - roles, groups, clients, token claims and
demonstration users - from Helm values, with a Job that can be run again and
again without breaking anything.

**In simple words:** the Keycloak chart builds the school office. This chart
fills in the office's records: which classes exist (groups), which badges
there are (roles), which doors accept a badge (clients) and a few example
students (users). If the records already exist, it leaves them alone.

## How it works

1. Helm renders the realm description into a ConfigMap. Passwords and client
   secrets are **not** in it - only markers such as `@@USER_PASSWORD:user1@@`.
2. A Job starts from the Keycloak image and runs `configure.sh`, which uses the
   official admin CLI (`kcadm.sh`).
3. The script waits for Keycloak (bounded retries), signs in with credentials
   mounted from a Secret, and:
   * creates the realm if it is missing;
   * imports roles, groups, clients and users with **"skip if it exists"**;
   * keeps client settings, client secrets and token mappers in step with the
     values (only for the clients listed here);
   * gives service accounts their roles;
   * verifies that everything exists.
4. The markers are replaced **inside the Job**, in a memory-backed folder, with
   values read from Kubernetes Secrets.

### What a re-run does and does not do

| Thing | First run | Later runs |
|---|---|---|
| Realm | created | settings untouched unless `manage.updateRealmSettings: true` |
| Roles, groups | created | skipped |
| Clients | created | redirect URIs, origins and flows updated when `manage.updateClients: true` |
| Client secrets | set from the Kubernetes Secret | set again to the same value; changes only if the Secret changed |
| Users | created with the password from the Secret | **skipped: passwords are never reset** |
| Anything you added by hand | - | left alone |
| Anything at all | - | **never deleted** |

### Helm hooks and Job lifecycle

The Job is a Helm *hook* (`post-install`, `post-upgrade`): Helm starts it after
the ConfigMap is in place and waits for it. A failed Job fails the Helm
command, so problems are visible at once. The previous Job is deleted only
when the next one starts (`before-hook-creation`), so you can read its log in
between. Hooks are not part of the release manifest: `helm uninstall` removes
the ConfigMap and leaves the realm in Keycloak untouched. Set `job.asHook:
false` to get an ordinary Job per revision instead.

### Why not a startup realm import?

Keycloak can import a realm file at start-up (`--import-realm`), but only when
the realm does not exist yet; it never updates an existing realm, it needs the
file (with any secrets) inside the Keycloak pod, and it ties realm changes to
Keycloak restarts. A separate Job keeps configuration independent of the
server and repeatable.

## Secrets it needs (all in the release namespace)

| Secret | Keys | Create with |
|---|---|---|
| `keycloak-admin` (or your own) | `username`, `password` | `scripts/24-keycloak/create-keycloak-admin-secret.sh` |
| `keycloak-demo-users` | one key per user name | `scripts/27-keycloak-users/create-keycloak-demo-users-secret.sh` |
| `<client>-oidc` per confidential client | `client-secret` | `scripts/26-keycloak-clients/create-keycloak-client-secret.sh` |

**Least privilege:** by default the Job signs in as the bootstrap
administrator. For anything beyond a demo, create a dedicated account whose
only power is `realm-admin` on this realm (plus `create-realm` for the very
first run), store its credentials in a Secret and set
`keycloak.credentialsSecret` and `keycloak.loginRealm`.

## Install

```bash
scripts/25-keycloak-realms/install-keycloak-realm.sh --profile kind
```

## Important values

| Value | Default | Meaning |
|---|---|---|
| `realm.name`, `realm.displayName` | `demorealm`, `Kubernetes Security Demo` | the realm |
| `realm.settings` | 5-minute access tokens, 30-minute idle session, single-use refresh tokens | token and session lifetimes |
| `roles`, `groups`, `clientRoles` | the demonstration set | what exists in the realm |
| `clients[]` | four clients | `type`, `flow`, exact `redirectUris`, `secretName`, `audiences` |
| `claims.groups`, `claims.roles` | `true` | add `groups` and `roles` claims to tokens |
| `users[]`, `usersSecret` | four users | names only; passwords come from the Secret |
| `manage.*` | see above | what later runs may change |

Built-in safety checks (the chart refuses to render):

* wildcard redirect URIs, post-logout URIs or web origins
* a confidential client without a Secret
* passwords or secrets written into values (`password`, `secret`, `credentials` keys)
* enabling the password grant (`directAccessGrants`)

## Demonstration identities

| User | Group | Roles received |
|---|---|---|
| `admin` | administrators | admin, developer, user |
| `developer` | developers | developer, user |
| `user1` | users | user |
| `viewer` | viewers | viewer |

| Client | Flow |
|---|---|
| `java-web-client` | Authorization Code with PKCE |
| `java-api-server` | resource server (checks tokens only) |
| `java-service-client` | Client Credentials (its service account has `service-reader` and `orders-read`) |
| `java-admin` | Authorization Code with PKCE |

## Troubleshooting

| Symptom | Likely cause | Check with |
|---|---|---|
| Job fails with "Could not sign in" | Keycloak not ready, or wrong credentials Secret | `get-keycloak-status`, `check-secret-exists --secret keycloak-admin` |
| "No password for user" | the users Secret lacks a key | `get-secret-keys --secret keycloak-demo-users` |
| pod `CreateContainerConfigError` | a client Secret does not exist in this namespace | `get-secrets`, `create-keycloak-client-secret` |
| login works but API answers 401 | audience mapper missing or wrong | `check-oidc-audience`, `configure-keycloak-audience` |
