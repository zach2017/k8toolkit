# 45-cleanup - Cleanup

Remove what demonstrations and tests left behind - and only that.

How the toolkit knows what it created:
  - Every Helm release it installs is noted in a small file on this
    computer (output/inventory/CONTEXT.tsv) together with the demonstration
    that installed it.
  - Every object it creates directly carries the label
    app.kubernetes.io/managed-by=k8s-platform-toolkit; test pods and load
    tests carry their own labels as well.
The cleanup scripts work from these two facts. Anything that was already in
the cluster before a demonstration, or that you created yourself, is not
touched.

Shared parts of the platform (Istio, KEDA, Keycloak, PostgreSQL, monitoring)
are never removed by accident: cleanup-demo leaves releases outside the
demonstration's own namespace alone unless you add --include-platform, and
every removal asks for confirmation.

Data: volumes that belonged to removed workloads (PersistentVolumeClaims)
are kept. Delete them yourself, on purpose, when you no longer need the
data.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `get-deployment-inventory` | Show what this toolkit has installed in the current cluster, and for which demonstration. | No | `./get-deployment-inventory.sh ` |
| `cleanup-test-pods` | Delete the test pods that the toolkit's network, mesh and token tests created. | Yes (asks first) | `./cleanup-test-pods.sh --namespace demo --dry-run` |
| `cleanup-load-tests` | Delete every load test Job that start-load-test created in a namespace. | Yes (asks first) | `./cleanup-load-tests.sh --namespace demo --dry-run` |
| `cleanup-demo-hosts` | Show the hosts-file lines of the demonstration, so that you can remove them yourself (nothing is changed). | No | `./cleanup-demo-hosts.sh ` |
| `cleanup-demo` | Remove what one demonstration created - its Helm releases, the objects the toolkit made in its namespace, test pods and load tests. | Yes (asks first) | `./cleanup-demo.sh --namespace demo --demo complete --dry-run` |

More: [docs/38-Cleanup-Guide.md](../../docs/38-Cleanup-Guide.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://helm.sh/docs/helm/helm_uninstall/>
- <https://kubernetes.io/docs/concepts/architecture/garbage-collection/>
