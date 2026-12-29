# 46-demos - Demonstrations

Run whole demonstrations with one command. Each run-*-demo script calls
the single-task scripts of the other categories in the right order - it
contains no logic of its own, so everything it does can also be done by
hand, step by step.

  run-basic-demo        cluster checks, a namespace, the public home page
  run-istio-demo        service mesh, gateway, HTTPS route
  run-keycloak-demo     PostgreSQL, Keycloak, the realm with users and roles
  run-sso-demo          the Java applications with single sign-on
  run-mtls-demo         mutual TLS in the mesh and in the Java applications
  run-keda-demo         KEDA and the autoscaling demonstration
  run-monitoring-demo   Prometheus, Grafana and the dashboards
  run-complete-demo     everything, in 36 steps
  verify-complete-demo  check the result (changes nothing)
  cleanup-complete-demo remove what the demonstration installed

Install or reuse: a component that is already in the cluster (PostgreSQL,
Istio, Keycloak, KEDA, Prometheus) is used as it is and NOT recorded as
installed by the demonstration, so a later cleanup leaves it alone.

Every run can be stopped and continued: --resume skips the steps that
already worked, --start-at and --stop-after choose a range, --skip leaves
steps out, --dry-run shows what would happen.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `run-basic-demo` | Run the smallest demonstration - check the cluster, create the namespace and deploy the public home page. | Yes | `./run-basic-demo.sh --namespace demo --profile kind --dry-run` |
| `run-istio-demo` | Install the service mesh with a gateway and an HTTPS route to the home page (or reuse an existing Istio). | Yes | `./run-istio-demo.sh --namespace demo --profile kind --dry-run` |
| `run-keycloak-demo` | Install PostgreSQL and Keycloak and configure the demonstration realm with its roles, groups, clients and users (or reuse what is there). | Yes | `./run-keycloak-demo.sh --namespace demo --profile kind --dry-run` |
| `run-sso-demo` | Build and deploy the Java applications with single sign-on and test the sign-in (needs Keycloak; run-keycloak-demo provides it). | Yes | `./run-sso-demo.sh --namespace demo --profile kind --dry-run` |
| `run-mtls-demo` | Switch on mutual TLS in the mesh step by step and deploy the two Java applications that do mutual TLS themselves. | Yes | `./run-mtls-demo.sh --namespace demo --profile kind --dry-run` |
| `run-keda-demo` | Install KEDA (or reuse it) and set up two autoscaling demonstrations - an event-driven one with a RabbitMQ queue that scales from zero, and one for java-api-server. | Yes | `./run-keda-demo.sh --namespace demo --profile kind --dry-run` |
| `run-monitoring-demo` | Install Prometheus and Grafana with the demonstration dashboards and alerts (or reuse an existing Prometheus). | Yes | `./run-monitoring-demo.sh --profile kind --dry-run` |
| `run-complete-demo` | Run the complete demonstration in 36 steps - cluster checks, PostgreSQL, Istio, Keycloak, the Java applications, security, and optionally mutual TLS, KEDA and monitoring. | Yes | `./run-complete-demo.sh --profile kind --namespace demo --dry-run` |
| `verify-complete-demo` | Check the complete demonstration again without changing anything - applications, sign-in, roles, mesh security and scaling. | No | `./verify-complete-demo.sh --namespace demo` |
| `cleanup-complete-demo` | Remove what the complete demonstration installed - by default only in the demonstration namespace. | Yes (asks first) | `./cleanup-complete-demo.sh --namespace demo --dry-run` |

More: [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kubernetes.io/docs/concepts/overview/>
- <https://istio.io/latest/docs/setup/getting-started/>
- <https://www.keycloak.org/getting-started/getting-started-kube>
