# 49-image-upgrades - Image List and Upgrades

One list of the image versions in use, and one safe way to change a version.

THE LIST. config/images.yaml has one entry per service: its image, the
version in use, the version before, and how a new version is rolled out.
Platform images (Keycloak, PostgreSQL, helper images) and chart versions
stay pinned in config/versions.yaml; list-images shows both together.

  list-images          the whole list
  get-running-images   what the pods really run, in every namespace
  compare-images       the list next to the cluster
  set-image-version    correct one entry by hand

THE UPGRADE. The new version is started NEXT TO the running one, as a
second "lane" with its own pods. It is tested before a single user reaches
it. Then Istio moves the requests from the old lane to the new one, in
steps. The old version keeps running until the new one has proven itself,
so going back takes seconds.

  upgrade-image                      the whole process in one command
  rollback-image-upgrade             go back, at any time

The single steps, when you want to drive by hand:

  check-image-upgrade-prerequisites  can this service be upgraded this way?
  start-image-upgrade                1. new version next to the old one
  test-image-candidate               2. test it before it gets requests
  shift-image-traffic                3. move the requests, step by step
  set-image-traffic                     (or set one share yourself)
  promote-image-upgrade              4. make it permanent, tidy up
  get-image-upgrade-status           where does the upgrade stand?

A service fits this process when it was installed with the chart
helm/java-application (every deploy-java-* script uses it). Services
whose requests Istio cannot split (no HTTP port, or TLS passed through
unread) have "strategy: rolling" in the list: upgrade-image then replaces
their pods one by one and lets Helm undo the change when they do not
become Ready.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `list-images` | Show the global image list - every service with its current and previous version, and every image and chart version the platform is pinned to. | No | `./list-images.sh ` |
| `get-running-images` | List every container image that pods run right now, per workload - in all namespaces, or in one. | No | `./get-running-images.sh ` |
| `compare-images` | Compare the image list with the cluster - does every service run the version the list says? | No | `./compare-images.sh ` |
| `set-image-version` | Write a version into the image list without rolling anything out (for example after a deployment made in another way). | No | `./set-image-version.sh --name java-api-server --tag 1.0.1 --dry-run` |
| `check-image-upgrade-prerequisites` | Check that a service can be upgraded with two lanes - list entry, running Helm release, Istio, routes, test pod and room for high availability. | No | `./check-image-upgrade-prerequisites.sh --name java-api-server` |
| `start-image-upgrade` | Start the new version of a service next to the running one (step 1 of an upgrade) - it gets no requests yet. | Yes | `./start-image-upgrade.sh --name java-api-server --tag 1.0.1 --dry-run` |
| `test-image-candidate` | Test the new version of a service before it gets any requests (step 2 of an upgrade) - pods, restarts, health endpoint and a smoke request. | No | `./test-image-candidate.sh --name java-api-server` |
| `set-image-traffic` | Send a share of the requests for a service to its new version and the rest to the current one - on every Istio route to the service. | Yes | `./set-image-traffic.sh --name java-api-server --percent 10 --dry-run` |
| `shift-image-traffic` | Move the requests to the new version step by step (step 3 of an upgrade), watch its health after every step, and go back by itself when it is unhealthy. | Yes | `./shift-image-traffic.sh --name java-api-server --dry-run` |
| `get-image-upgrade-status` | Show where an upgrade stands - the version of each lane, ready pods, the share of requests on every route and the health of the new version. | No | `./get-image-upgrade-status.sh --name java-api-server` |
| `promote-image-upgrade` | Make the new version the current one (step 4 of an upgrade) - all requests go to it, the main release is upgraded, the extra lane is removed and the image list is updated. | Yes | `./promote-image-upgrade.sh --name java-api-server --dry-run` |
| `rollback-image-upgrade` | Go back to the version before - in seconds while an upgrade is in progress, and by rolling out the previous version again after it was finished. | Yes | `./rollback-image-upgrade.sh --name java-api-server --dry-run` |
| `upgrade-image` | Upgrade one service to a new image version in one command - new version next to the old one, tests, requests moved with Istio, made permanent - and back by itself when a check fails. | Yes | `./upgrade-image.sh --name java-api-server --tag 1.0.1 --dry-run` |

More: [docs/46-Image-List-and-Upgrades.md](../../docs/46-Image-List-and-Upgrades.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://istio.io/latest/docs/concepts/traffic-management/>
- <https://istio.io/latest/docs/reference/config/networking/virtual-service/>
- <https://istio.io/latest/docs/tasks/traffic-management/traffic-shifting/>
- <https://kubernetes.io/docs/concepts/workloads/controllers/deployment/>
- <https://helm.sh/docs/helm/helm_upgrade/>
