# 12-storage - Storage

Inspect storage classes, PersistentVolumes and PersistentVolumeClaims, create
and expand claims, check mounts and capacity, and work with volume snapshots
where the cluster supports them. Deleting a claim can destroy data, so it
always asks for an explicit confirmation.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `get-storage-classes` | List StorageClasses with provisioner, reclaim policy and which one is the default. | No | `./get-storage-classes.sh ` |
| `get-persistent-volumes` | List PersistentVolumes with capacity, reclaim policy, status and the claim that uses them. | No | `./get-persistent-volumes.sh ` |
| `get-persistent-volume-claims` | List PersistentVolumeClaims with status, bound volume, size and storage class. | No | `./get-persistent-volume-claims.sh --namespace demo` |
| `describe-persistent-volume` | Print the full kubectl description of one PersistentVolume. | No | `./describe-persistent-volume.sh --name demo-pv` |
| `describe-persistent-volume-claim` | Print the full kubectl description of one PersistentVolumeClaim, including events and the pods that use it. | No | `./describe-persistent-volume-claim.sh --namespace demo --name demo-data` |
| `create-persistent-volume-claim` | Create or update a PersistentVolumeClaim (a request for a disk). | Yes | `./create-persistent-volume-claim.sh --namespace demo --name demo-data --size 1Gi` |
| `expand-persistent-volume-claim` | Increase the size of a PersistentVolumeClaim (shrinking is not possible). | Yes | `./expand-persistent-volume-claim.sh --namespace demo --name demo-data --size 2Gi --dry-run` |
| `delete-persistent-volume-claim` | Delete a PersistentVolumeClaim after an explicit confirmation; this can destroy the stored data. | Yes (asks first) | `./delete-persistent-volume-claim.sh --namespace demo --name demo-data --dry-run` |
| `get-unbound-volumes` | List PersistentVolumeClaims and PersistentVolumes that are not Bound (Pending, Lost, Available, Released, Failed). | No | `./get-unbound-volumes.sh ` |
| `check-volume-mounts` | Check that the claims pods want to mount exist and are bound, and show mount errors from recent events. | No | `./check-volume-mounts.sh --namespace demo` |
| `check-storage-capacity` | Check that a default StorageClass exists, that claims are provisioned and that nodes are not short of disk. | No | `./check-storage-capacity.sh --namespace demo` |
| `get-volume-snapshots` | List VolumeSnapshots, after checking that the cluster supports snapshots. | No | `./get-volume-snapshots.sh --namespace demo` |
| `create-volume-snapshot` | Create a VolumeSnapshot of a PersistentVolumeClaim, after checking that the cluster supports snapshots. | Yes | `./create-volume-snapshot.sh --namespace demo --name demo-data-snap --claim demo-data --dry-run` |
| `restore-volume-snapshot` | Create a NEW PersistentVolumeClaim from a VolumeSnapshot (the original claim is not touched). | Yes | `./restore-volume-snapshot.sh --namespace demo --name demo-data-restored --snapshot demo-data-snap --size 1Gi --dry-run` |

More: [docs/02-Kubernetes-Basics.md](../../docs/02-Kubernetes-Basics.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kubernetes.io/docs/concepts/storage/persistent-volumes/>
- <https://kubernetes.io/docs/concepts/storage/storage-classes/>
- <https://kubernetes.io/docs/concepts/storage/volume-snapshots/>
