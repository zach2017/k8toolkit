# 03-contexts - Kubernetes Contexts

A context names a cluster, a user and a default namespace in your kubeconfig.
Every toolkit script passes --context explicitly to kubectl; only
switch-context and switch-namespace change what your kubeconfig points at.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `get-current-context` | Print the context that toolkit scripts will use right now. | No | `./get-current-context.sh ` |
| `list-contexts` | List every context in the kubeconfig and mark the current one. | No | `./list-contexts.sh ` |
| `describe-context` | Show the cluster address, user and sign-in method of one context, without secrets. | No | `./describe-context.sh ` |
| `switch-context` | Change the current context of your kubeconfig. | No | `./switch-context.sh --name kind-demo-cluster` |
| `validate-context` | Check that a context exists, reaches its cluster and can sign in. | No | `./validate-context.sh ` |
| `backup-kubeconfig` | Copy your kubeconfig file(s) to a backup folder with owner-only permissions. | No | `./backup-kubeconfig.sh ` |
| `list-clusters` | List the clusters defined in the kubeconfig with their API server addresses. | No | `./list-clusters.sh ` |

More: [docs/02-Kubernetes-Basics.md](../../docs/02-Kubernetes-Basics.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kubernetes.io/docs/concepts/configuration/organize-cluster-access-kubeconfig/>
- <https://kubernetes.io/docs/tasks/access-application-cluster/configure-access-multiple-clusters/>
