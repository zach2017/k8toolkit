# 13-configmaps - ConfigMaps

List, show, create, update, export and delete ConfigMaps. A ConfigMap holds
ordinary settings (not passwords) that pods read as environment variables or
files.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `get-configmaps` | List ConfigMaps with the names of their keys. | No | `./get-configmaps.sh --namespace demo` |
| `describe-configmap` | Show the keys and values of one ConfigMap. | No | `./describe-configmap.sh --namespace demo --configmap demo-config` |
| `create-configmap` | Create or update a ConfigMap from KEY=VALUE pairs given on the command line. | Yes | `./create-configmap.sh --namespace demo --name demo-config --data greeting=hello --data environment=demo` |
| `create-configmap-from-file` | Create or update a ConfigMap from files (one key per file) or from an env file of KEY=VALUE lines. | Yes | `./create-configmap-from-file.sh --namespace demo --name app-settings --file ./application.yaml` |
| `update-configmap` | Set or remove individual keys of an existing ConfigMap without touching the other keys. | Yes | `./update-configmap.sh --namespace demo --name demo-config --data greeting=hi --dry-run` |
| `export-configmap` | Save one ConfigMap as a clean YAML file that can be applied to another namespace or cluster. | No | `./export-configmap.sh --namespace demo --configmap demo-config` |
| `delete-configmap` | Delete a ConfigMap after confirmation, warning when pods still use it. | Yes (asks first) | `./delete-configmap.sh --namespace demo --configmap demo-config --dry-run` |

More: [docs/02-Kubernetes-Basics.md](../../docs/02-Kubernetes-Basics.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kubernetes.io/docs/concepts/configuration/configmap/>
- <https://kubernetes.io/docs/tasks/configure-pod-container/configure-pod-configmap/>
