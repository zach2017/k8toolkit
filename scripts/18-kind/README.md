# 18-kind - Kind (local clusters)

Work with an EXISTING local Kind cluster: list clusters and nodes, load
images, set up and check a local registry on localhost:5001, and inspect
the Docker network and port mappings. The toolkit does not create or delete
Kind clusters.

Five different things are called "localhost" on a Kind computer:
  - your computer: localhost:5001 is the registry you publish there;
  - a Docker container: localhost is that container only;
  - a Kind node (itself a container): localhost is that node;
  - a pod: localhost is that pod;
  - the registry container: reachable from nodes as kind-registry:5000.
Images are therefore NAMED localhost:5001/app:tag, and each node is told
that this name is served by http://kind-registry:5000.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `list-kind-clusters` | List the Kind clusters on this computer. | No | `./list-kind-clusters.sh ` |
| `get-kind-nodes` | List the node containers of a Kind cluster with image, status and published ports. | No | `./get-kind-nodes.sh --cluster-name demo-cluster` |
| `get-kind-cluster-status` | Check that a Kind cluster exists, its node containers run and its API server answers. | No | `./get-kind-cluster-status.sh --cluster-name demo-cluster` |
| `get-kind-kubeconfig` | Save the kubeconfig of a Kind cluster to a private file (it contains an administrator key). | No | `./get-kind-kubeconfig.sh --cluster-name demo-cluster` |
| `load-image-into-kind` | Copy a local Docker image straight into the nodes of a Kind cluster (no registry needed). | No | `./load-image-into-kind.sh --image java-api-server:1.0.0 --cluster-name demo-cluster` |
| `load-image-archive-into-kind` | Load images from a tar archive into the nodes of a Kind cluster. | No | `./load-image-archive-into-kind.sh --archive ./output/images.tar --cluster-name demo-cluster` |
| `create-local-registry` | Start a local container registry on localhost:5001 (or show that it already runs). | No | `./create-local-registry.sh ` |
| `connect-kind-registry` | Teach the nodes of a Kind cluster that localhost:5001 means the local registry container. | Yes | `./connect-kind-registry.sh --cluster-name demo-cluster` |
| `check-kind-registry` | Check that the local registry runs, is reachable from this computer and is wired into the Kind nodes. | No | `./check-kind-registry.sh --cluster-name demo-cluster` |
| `check-kind-network` | Inspect the Docker network of Kind and explain which address means what. | No | `./check-kind-network.sh --cluster-name demo-cluster` |
| `check-kind-port-mappings` | Show which ports of a Kind cluster are published on this computer and what to do when none are. | No | `./check-kind-port-mappings.sh --cluster-name demo-cluster` |

More: [docs/07-Kind-Guide.md](../../docs/07-Kind-Guide.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kind.sigs.k8s.io/docs/user/quick-start/>
- <https://kind.sigs.k8s.io/docs/user/local-registry/>
- <https://kind.sigs.k8s.io/docs/user/loadbalancer/>
