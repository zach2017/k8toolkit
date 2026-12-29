# 40-restore - Restore

Put a backup made by the backup scripts back into a cluster - into the
namespace it came from, another namespace, or another cluster.

Every restore follows the same safe steps:
  1. Check the backup's checksums. A changed or incomplete backup is refused.
  2. Look for objects that ALREADY EXIST in the target namespace. If there
     are any, stop and list them - nothing is changed - unless you said
     what to do: --if-exists skip (keep what is there) or
     --if-exists overwrite (replace it with the backup).
  3. Check that the target cluster knows every kind in the backup (the CRDs
     of Istio, KEDA, cert-manager ... must be installed first).
  4. Apply the files in a safe order: service accounts and RBAC, then
     ConfigMaps (and Secrets), volume claims, Services, workloads,
     autoscalers, network and mesh rules.
--dry-run sends everything to the API server for checking and changes
nothing.

Restoring into ANOTHER namespace works for the objects themselves. Text
inside objects that names the old namespace - a host such as
shop.demo.svc.cluster.local, a mesh principal cluster.local/ns/demo/sa/shop
- is not rewritten; the script lists the files to review. Service accounts
named in RoleBindings are adjusted.

Data is not restored by these scripts. Restore databases with
restore-keycloak-database or restore-postgresql.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `restore-namespace` | Restore everything in a backup folder into a namespace, in a safe order, after checking for conflicts. | Yes | `./restore-namespace.sh --namespace demo --backup-dir ./backups/namespace-demo-20261228T180000Z --dry-run` |
| `restore-application` | Restore one application from a backup made by backup-application. | Yes | `./restore-application.sh --namespace demo --backup-dir ./backups/application-java-api-server-demo-20261228T180000Z --dry-run` |
| `restore-secrets` | Restore the Secrets of a backup from its encrypted file (asks for the passphrase without showing it). | Yes | `./restore-secrets.sh --namespace demo --backup-dir ./backups/secrets-demo-20261228T180000Z --dry-run` |
| `restore-helm-release` | Reinstall a Helm release from a backup - the saved chart version and values, with a chart you name. | Yes | `./restore-helm-release.sh --namespace demo --backup-dir ./backups/helm-java-api-server-demo-20261228T180000Z --chart ./helm/java-application --dry-run` |
| `restore-keycloak-realm` | Bring realm objects (clients, roles, groups, optionally users) from an export file back into an existing realm. | Yes | `./restore-keycloak-realm.sh --file ./backups/keycloak/realm-demorealm-20261228T180000Z/demorealm-realm.json --dry-run` |
| `restore-keycloak-database` | Replace Keycloak's database with a dump made by backup-keycloak-database, then restart Keycloak. | Yes (asks first) | `./restore-keycloak-database.sh --backup-file ./backups/keycloak/keycloak-20261228T180000Z.dump` |
| `verify-restore` | Compare a namespace with a backup after a restore - is every object there, and are the workloads ready? | No | `./verify-restore.sh --namespace demo --backup-dir ./backups/namespace-demo-20261228T180000Z` |
| `restore-deployment` | Restore only the Deployments of a backup. | Yes | `./restore-deployment.sh --namespace demo --backup-dir ./backups/namespace-demo-20261228T180000Z --dry-run` |
| `restore-service` | Restore only the Services of a backup. | Yes | `./restore-service.sh --namespace demo --backup-dir ./backups/namespace-demo-20261228T180000Z --dry-run` |
| `restore-configmaps` | Restore only the ConfigMaps of a backup. | Yes | `./restore-configmaps.sh --namespace demo --backup-dir ./backups/namespace-demo-20261228T180000Z --dry-run` |
| `restore-rbac` | Restore only the access rules of a backup (ServiceAccounts, Roles, RoleBindings, saved ClusterRoles). | Yes | `./restore-rbac.sh --namespace demo --backup-dir ./backups/namespace-demo-20261228T180000Z --dry-run` |
| `restore-istio-configuration` | Restore only the Istio configuration of a backup (gateways, routes, destination rules, security policies). | Yes | `./restore-istio-configuration.sh --namespace demo --backup-dir ./backups/namespace-demo-20261228T180000Z --dry-run` |
| `restore-keda-configuration` | Restore only the KEDA configuration of a backup (ScaledObjects, ScaledJobs, TriggerAuthentications). | Yes | `./restore-keda-configuration.sh --namespace demo --backup-dir ./backups/namespace-demo-20261228T180000Z --dry-run` |

More: [docs/31-Backup-and-Restore.md](../../docs/31-Backup-and-Restore.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kubernetes.io/docs/reference/kubectl/generated/kubectl_apply/>
- <https://kubernetes.io/docs/concepts/storage/volume-snapshots/>
