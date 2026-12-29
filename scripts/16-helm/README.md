# 16-helm - Helm

Manage Helm repositories, charts and releases: search, download, lint,
render, validate, diff, install, upgrade, roll back, uninstall and test.
Versions are always pinned, change scripts support --dry-run, and outputs
that can contain passwords (release values, manifests) are redacted unless
you ask for them with --show-secrets. Helm 3 (3.14 or newer) and Helm 4 are
both supported; where their flags differ the scripts pick the right one.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `get-helm-version` | Show the installed Helm version and whether it is Helm 3 or Helm 4. | No | `./get-helm-version.sh ` |
| `list-helm-repositories` | List the chart repositories configured on this computer. | No | `./list-helm-repositories.sh ` |
| `add-helm-repository` | Add a chart repository to this computer (or refresh its address). | No | `./add-helm-repository.sh --name prometheus-community --repo-url https://prometheus-community.github.io/helm-charts` |
| `update-helm-repositories` | Download the newest chart lists of the configured repositories. | No | `./update-helm-repositories.sh ` |
| `remove-helm-repository` | Remove a chart repository from this computer. | No | `./remove-helm-repository.sh --name demo-repo --yes` |
| `search-helm-chart` | Search the configured repositories (or Artifact Hub) for a chart. | No | `./search-helm-chart.sh --search keycloak` |
| `get-helm-chart-versions` | List the available versions of one chart, newest first. | No | `./get-helm-chart-versions.sh --chart kedacore/keda` |
| `download-helm-chart` | Download one pinned chart version as a .tgz file (for review or for air-gapped use). | No | `./download-helm-chart.sh --chart kedacore/keda --chart-version 2.21.2` |
| `get-helm-default-values` | Print the default values of a chart (the settings you can override). | No | `./get-helm-default-values.sh --chart ./helm/java-application` |
| `lint-helm-chart` | Check a local chart for mistakes (helm lint), optionally with values files. | No | `./lint-helm-chart.sh --chart ./helm/java-application` |
| `template-helm-chart` | Render a chart to plain Kubernetes manifests on this computer, without installing anything. | No | `./template-helm-chart.sh --namespace demo --release grocery-api --chart ./helm/java-application --values ./helm/java-application/values-kind.yaml --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0` |
| `validate-helm-chart` | Lint a chart, render it and ask the API server to validate the result (server-side dry run). | No | `./validate-helm-chart.sh --namespace demo --release grocery-api --chart ./helm/java-application --values ./helm/java-application/values-kind.yaml --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0` |
| `package-helm-chart` | Package a local chart folder into a versioned .tgz file. | No | `./package-helm-chart.sh --chart ./helm/java-application` |
| `list-helm-releases` | List Helm releases with status, chart and app version, including failed and pending ones. | No | `./list-helm-releases.sh --namespace demo` |
| `get-helm-release-status` | Show the status, revision, last deployment time and notes of one release. | No | `./get-helm-release-status.sh --namespace demo --release demo-release` |
| `get-helm-release-values` | Print the values a release was installed with; password-like values are hidden. | No | `./get-helm-release-values.sh --namespace demo --release demo-release` |
| `get-helm-release-manifest` | Print the Kubernetes manifests a release installed; values of Secret objects are hidden. | No | `./get-helm-release-manifest.sh --namespace demo --release demo-release` |
| `get-helm-release-history` | Show the revisions of a release with status, chart version and description. | No | `./get-helm-release-history.sh --namespace demo --release demo-release` |
| `diff-helm-release` | Show what an install or upgrade would change in the cluster, without changing anything. | No | `./diff-helm-release.sh --namespace demo --release grocery-api --chart ./helm/java-application --values ./helm/java-application/values-kind.yaml --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0` |
| `install-helm-chart` | Install a chart as a release (or upgrade it when it already exists), pinned and with a wait. | Yes | `./install-helm-chart.sh --namespace demo --release grocery-api --chart ./helm/java-application --values ./helm/java-application/values-kind.yaml --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0` |
| `upgrade-helm-chart` | Upgrade an existing release to a new chart version or new values, pinned and with a wait. | Yes | `./upgrade-helm-chart.sh --namespace demo --release grocery-api --chart ./helm/java-application --values ./helm/java-application/values-kind.yaml --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.1 --rollback-on-failure` |
| `rollback-helm-release` | Return a release to its previous revision (or to a chosen one). | Yes | `./rollback-helm-release.sh --namespace demo --release demo-release --dry-run` |
| `uninstall-helm-release` | Remove a release and the objects it installed, after confirmation. | Yes (asks first) | `./uninstall-helm-release.sh --namespace demo --release demo-release --dry-run` |
| `test-helm-release` | Run the test hooks of a release (the pods in the chart's tests folder). | Yes | `./test-helm-release.sh --namespace demo --release demo-release` |
| `check-helm-errors` | Find releases that are failed or stuck and explain how to recover. | No | `./check-helm-errors.sh --all-namespaces` |

More: [docs/12-Helm-Command-Reference.md](../../docs/12-Helm-Command-Reference.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://helm.sh/docs/>
- <https://helm.sh/docs/topics/charts/>
- <https://helm.sh/docs/chart_best_practices/>
- <https://helm.sh/docs/faq/troubleshooting/>
