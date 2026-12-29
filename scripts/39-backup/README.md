# 39-backup - Backup

Save the configuration of a namespace (or a part of it) into a folder that
can be restored later - into the same place, another namespace or another
cluster.

Two very different things are called "backup":
  1. MANIFEST backups - the Kubernetes objects: Deployments, Services,
     ConfigMaps, routing rules, policies. Small text files. This is what
     most scripts here make.
  2. DATA backups - what applications have stored: the rows in a database,
     the files in a volume. Manifests do not contain them. Use
     backup-keycloak-database, backup-postgresql and backup-persistent-data.
You need both to rebuild a system.

What every manifest backup contains: a time stamp, the source cluster and
namespace, an inventory, a list of what each workload depends on, the
objects cleaned of cluster-generated fields, and SHA-256 checksums.

Secrets: by default only their NAMES and key names are recorded - never the
values. With --include-secrets the values are stored too, encrypted with a
passphrase (AES-256). The passphrase comes from a protected file or a hidden
prompt, never from the command line. Without it the Secrets cannot be read
back, so keep it somewhere safe and separate from the backup.

A backup folder is created with owner-only permissions. Treat it as
internal even without secret values: ConfigMaps and manifests describe your
system.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `backup-namespace` | Back up the configuration of a whole namespace - workloads, Services, ConfigMaps, RBAC, Istio, KEDA, monitoring and certificate objects. | No | `./backup-namespace.sh --namespace demo` |
| `backup-application` | Back up everything that belongs to one application - every object that carries its name label. | No | `./backup-application.sh --namespace demo --name java-api-server` |
| `backup-persistent-data` | Take volume snapshots of PersistentVolumeClaims - only when the cluster's storage supports snapshots; otherwise explain what to do instead. | Yes | `./backup-persistent-data.sh --namespace database --dry-run` |
| `backup-helm-release` | Save what is needed to reinstall a Helm release - chart name and version, and the values it was installed with. | No | `./backup-helm-release.sh --namespace demo --release java-api-server` |
| `backup-keycloak-realm` | Export a Keycloak realm's configuration (settings, clients without secrets, roles, groups) into the backup folder. | No | `./backup-keycloak-realm.sh ` |
| `backup-keycloak-database` | Dump Keycloak's PostgreSQL database into a local file - the complete, restorable state of Keycloak. | No | `./backup-keycloak-database.sh ` |
| `validate-backup` | Check a backup folder - all files present and unchanged (checksums), readable, and what it contains. | No | `./validate-backup.sh --backup-dir ./backups/namespace-demo-20261228T180000Z` |
| `backup-deployment` | Back up one Deployment as a portable manifest. | No | `./backup-deployment.sh --namespace demo --deployment grocery-api` |
| `backup-service` | Back up one Service as a portable manifest. | No | `./backup-service.sh --namespace demo --service grocery-api` |
| `backup-configmaps` | Back up the ConfigMaps of a namespace. | No | `./backup-configmaps.sh --namespace demo` |
| `backup-istio-configuration` | Back up the Istio configuration of a namespace (gateways, routes, destination rules, security policies, telemetry). | No | `./backup-istio-configuration.sh --namespace demo` |
| `backup-keda-configuration` | Back up the KEDA configuration of a namespace (ScaledObjects, ScaledJobs, TriggerAuthentications). | No | `./backup-keda-configuration.sh --namespace demo` |
| `backup-secrets` | Record which Secrets a namespace has (names and key names) - and, only on request, their values in encrypted form. | No | `./backup-secrets.sh --namespace demo` |
| `backup-rbac` | Back up the access rules of a namespace - ServiceAccounts, Roles and RoleBindings (and labelled ClusterRoles on request). | No | `./backup-rbac.sh --namespace demo` |

More: [docs/31-Backup-and-Restore.md](../../docs/31-Backup-and-Restore.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kubernetes.io/docs/concepts/cluster-administration/manage-deployment/>
- <https://kubernetes.io/docs/concepts/storage/volume-snapshots/>
- <https://helm.sh/docs/helm/helm_get_values/>
