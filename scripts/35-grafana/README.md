# 35-grafana - Grafana dashboards

Work with Grafana: its administrator secret, data sources, dashboards and a
safe way to open it.

Grafana normally arrives with the monitoring stack (install-prometheus).
install-grafana is only for clusters that have Prometheus from somewhere
else and no Grafana.

Dashboards and data sources are loaded from ConfigMaps: a small helper
container inside the Grafana pod watches for ConfigMaps with the label
grafana_dashboard or grafana_datasource and hands them to Grafana. Nothing
is clicked together by hand, so everything can be repeated and reviewed.

Grafana is never exposed outside the cluster by these scripts. Open it with
port-forward-grafana; publish it only behind your gateway with sign-in.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `create-grafana-admin-secret` | Create the Secret with Grafana's administrator (user name and a generated or given password). | Yes | `./create-grafana-admin-secret.sh --dry-run` |
| `install-grafana` | Install a standalone Grafana (only for clusters that do not already have the one from the monitoring stack). | Yes | `./install-grafana.sh --dry-run` |
| `uninstall-grafana` | Remove the standalone Grafana (dashboards and data sources kept in ConfigMaps stay). | Yes (asks first) | `./uninstall-grafana.sh --dry-run` |
| `get-grafana-status` | Show the state of Grafana - pods, Service, administrator secret, data sources and dashboards. | No | `./get-grafana-status.sh ` |
| `configure-grafana-datasource` | Add or update a Grafana data source (Prometheus, Jaeger, Loki or Tempo) through a labelled ConfigMap. | Yes | `./configure-grafana-datasource.sh --name jaeger --type jaeger --url http://jaeger.monitoring.svc.cluster.local:16686 --dry-run` |
| `get-grafana-datasources` | List the ConfigMaps that provide Grafana data sources. | No | `./get-grafana-datasources.sh ` |
| `import-grafana-dashboard` | Load a dashboard (a JSON file exported from Grafana) into Grafana through a labelled ConfigMap. | Yes | `./import-grafana-dashboard.sh --name java-applications --file ./helm/monitoring/dashboards/java-applications.json --folder Toolkit --dry-run` |
| `list-grafana-dashboards` | List the dashboards that are provided to Grafana through ConfigMaps, with their folder. | No | `./list-grafana-dashboards.sh ` |
| `port-forward-grafana` | Forward a local port to Grafana (for your eyes only) and say how to sign in. | No | `./port-forward-grafana.sh ` |

More: [docs/28-Grafana-Dashboards.md](../../docs/28-Grafana-Dashboards.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://grafana.com/docs/grafana/latest/administration/provisioning/>
- <https://github.com/grafana-community/helm-charts/tree/main/charts/grafana>
- <https://grafana.com/docs/grafana/latest/dashboards/>
