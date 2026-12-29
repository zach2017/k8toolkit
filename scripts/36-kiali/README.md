# 36-kiali - Kiali (service mesh console)

Install and use Kiali, the console that draws the service mesh: which
service calls which, how much traffic flows, where errors happen, and
whether connections use mutual TLS.

Kiali reads from Prometheus (traffic numbers), the Kubernetes API
(configuration) and, optionally, Jaeger (traces). Without Prometheus its
graph stays empty.

The toolkit installs Kiali read-only (view_only_mode), signs you in with a
Kubernetes token (never anonymously) and does not expose it outside the
cluster. Open it with port-forward-kiali.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `install-kiali` | Install the Kiali server with its official Helm chart (read-only, token sign-in, not exposed). | Yes | `./install-kiali.sh --dry-run` |
| `uninstall-kiali` | Remove the Kiali server (nothing in the mesh depends on it). | Yes (asks first) | `./uninstall-kiali.sh --dry-run` |
| `get-kiali-status` | Show the state of Kiali - pods, Service, sign-in method and the services it reads from. | No | `./get-kiali-status.sh ` |
| `configure-kiali` | Point Kiali at Prometheus, Grafana and Jaeger (re-applies the Helm release with the new addresses). | Yes | `./configure-kiali.sh --tracing-address http://jaeger.monitoring.svc.cluster.local:16686 --dry-run` |
| `get-kiali-login-token` | Create a short-lived Kubernetes token for signing in to Kiali and save it to a private file (it is not shown). | Yes | `./get-kiali-login-token.sh --token-file ./secrets/kiali-token.txt` |
| `port-forward-kiali` | Forward a local port to the Kiali console (for your eyes only). | No | `./port-forward-kiali.sh ` |

More: [docs/29-Kiali-and-Tracing.md](../../docs/29-Kiali-and-Tracing.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kiali.io/docs/installation/installation-guide/install-with-helm/>
- <https://kiali.io/docs/configuration/authentication/token/>
- <https://kiali.io/docs/configuration/p8s-jaeger-grafana/>
