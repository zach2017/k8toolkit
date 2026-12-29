# 20-istio - Istio (installation and management)

Install, inspect, upgrade and remove a self-managed Istio service mesh with
Helm, in separate ordered stages, and work with an Istio that Azure AKS
manages for you. Sidecar mode is the main architecture of this toolkit.

Installation order (each stage has its own script and its own check):
  1. check-istio-prerequisites     5. install-istio-gateway, verify-istio-gateway
  2. detect-istio-installation     6. enable-sidecar-injection (per namespace)
  3. add-istio-repository          7. restart-injected-deployment, verify-sidecars
  4. install-istio-base, verify-istio-base, install-istiod, verify-istiod

If AKS manages Istio (the "Istio add-on"), the install, upgrade and uninstall
scripts refuse to run: two control planes fighting over the same pods is the
worst kind of outage. Use the read-only scripts and enable-sidecar-injection
with --revision instead.

Ambient mode (no sidecars) is a different data plane. The scripts never mix
the two: enable-sidecar-injection refuses a namespace that is labelled for
ambient mode.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `check-istio-prerequisites` | Check that this cluster and this computer are ready for a self-managed Istio installation. | No | `./check-istio-prerequisites.sh ` |
| `get-istio-version` | Show the Istio version of the control plane, the gateways and this computer's istioctl. | No | `./get-istio-version.sh ` |
| `detect-istio-installation` | Find out whether Istio is installed, by whom (Helm or the AKS add-on) and in which mode. | No | `./detect-istio-installation.sh ` |
| `add-istio-repository` | Add the official Istio Helm chart repository to this computer (or refresh it). | No | `./add-istio-repository.sh ` |
| `get-istio-chart-versions` | List the chart versions that the Istio repository offers, newest first. | No | `./get-istio-chart-versions.sh ` |
| `install-istio-base` | Stage 1 of the Istio installation: install the base chart (CRDs and cluster-wide resources). | Yes | `./install-istio-base.sh --dry-run` |
| `verify-istio-base` | Verify stage 1 - the Istio base release is deployed and every Istio CRD is established. | No | `./verify-istio-base.sh ` |
| `install-istiod` | Stage 2 of the Istio installation: install the control plane (istiod). | Yes | `./install-istiod.sh --dry-run` |
| `verify-istiod` | Verify stage 2 - istiod is running, its Service has endpoints and its admission webhooks exist. | No | `./verify-istiod.sh ` |
| `install-istio-gateway` | Stage 3 of the Istio installation: install the ingress gateway (the front door of the mesh). | Yes | `./install-istio-gateway.sh --dry-run` |
| `verify-istio-gateway` | Verify stage 3 - the ingress gateway pods are ready and the Service has an address. | No | `./verify-istio-gateway.sh ` |
| `get-ingress-gateway-status` | Show the ingress gateway pods, Service address, ports and the Gateway resources bound to it. | No | `./get-ingress-gateway-status.sh ` |
| `get-ingress-gateway-logs` | Show the access and error log of the ingress gateway (every request that came in through the front door). | No | `./get-ingress-gateway-logs.sh --tail 50` |
| `port-forward-ingress-gateway` | Forward local ports to the ingress gateway so that the demo host names work on a computer without a load balancer. | No | `./port-forward-ingress-gateway.sh ` |
| `get-istio-status` | Show a one-page health summary of the mesh - control plane, gateways, CRDs, injection and proxies. | No | `./get-istio-status.sh ` |
| `get-istio-components` | List the Istio workloads (control plane, gateways, CNI, ztunnel) with readiness and image. | No | `./get-istio-components.sh ` |
| `get-istio-crds` | List the Istio CustomResourceDefinitions with API group, served versions and age. | No | `./get-istio-crds.sh ` |
| `get-istio-revisions` | List the installed Istio control plane revisions and the tags that point to them. | No | `./get-istio-revisions.sh ` |
| `get-istio-proxies` | List the pods that have an Istio sidecar proxy, with the proxy image and pod state. | No | `./get-istio-proxies.sh --namespace demo` |
| `get-istio-proxy-status` | Show whether every proxy has received the latest configuration from istiod (SYNCED or STALE). | No | `./get-istio-proxy-status.sh ` |
| `get-istio-proxy-config` | Show the complete configuration of one pod's sidecar proxy (listeners, routes, clusters, endpoints, secrets) in one view. | No | `./get-istio-proxy-config.sh --namespace demo --pod grocery-api-7c9d8b6f5-abcde` |
| `get-istio-errors` | Collect the signs of trouble in the mesh - unready components, warning events and known errors in the istiod log. | No | `./get-istio-errors.sh ` |
| `analyze-istio` | Run Istio's configuration analyzer to find mistakes in routing and security resources. | No | `./analyze-istio.sh --namespace demo` |
| `check-sidecar-injection` | Check whether a namespace is set up for sidecar injection and whether its pods really have sidecars. | No | `./check-sidecar-injection.sh --namespace demo` |
| `enable-sidecar-injection` | Label a namespace so that new pods in it get an Istio sidecar. | Yes | `./enable-sidecar-injection.sh --namespace demo --dry-run` |
| `disable-sidecar-injection` | Remove the injection labels from a namespace so that new pods get no sidecar. | Yes | `./disable-sidecar-injection.sh --namespace demo --dry-run` |
| `restart-injected-deployment` | Restart the Deployments of a namespace (or one of them) so that their pods are created again with a sidecar. | Yes | `./restart-injected-deployment.sh --namespace demo --deployment grocery-api --dry-run` |
| `verify-sidecars` | Verify that every running pod of a namespace has a ready sidecar proxy. | No | `./verify-sidecars.sh --namespace demo` |
| `uninstall-istio-gateway` | Remove the ingress gateway release (the Gateway resources and routes are kept). | Yes (asks first) | `./uninstall-istio-gateway.sh --dry-run` |
| `uninstall-istiod` | Remove the Istio control plane release (running sidecars keep their last configuration). | Yes (asks first) | `./uninstall-istiod.sh --dry-run` |
| `uninstall-istio-base` | Remove the Istio base release. The CRDs (and with them all Istio resources) are kept unless --delete-crds is given. | Yes (asks first) | `./uninstall-istio-base.sh --dry-run` |
| `get-istio-listeners` | Show the listeners (the ports the proxy accepts traffic on) of one pod's sidecar proxy. | No | `./get-istio-listeners.sh --namespace demo --pod grocery-api-7c9d8b6f5-abcde` |
| `get-istio-routes` | Show the HTTP routes (which host and path goes to which cluster) of one pod's sidecar proxy. | No | `./get-istio-routes.sh --namespace demo --pod grocery-api-7c9d8b6f5-abcde` |
| `get-istio-clusters` | Show the clusters (the destinations the proxy knows, with their TLS settings) of one pod's sidecar proxy. | No | `./get-istio-clusters.sh --namespace demo --pod grocery-api-7c9d8b6f5-abcde` |
| `get-istio-endpoints` | Show the endpoints (the pod addresses behind each destination, with health) of one pod's sidecar proxy. | No | `./get-istio-endpoints.sh --namespace demo --pod grocery-api-7c9d8b6f5-abcde` |
| `get-istio-certificates` | Show the certificates (the workload identity the proxy presents for mutual TLS) of one pod's sidecar proxy. | No | `./get-istio-certificates.sh --namespace demo --pod grocery-api-7c9d8b6f5-abcde` |
| `upgrade-istio-base` | Upgrade the Istio base chart (CRDs) release to the pinned (or given) chart version. | Yes | `./upgrade-istio-base.sh --dry-run` |
| `upgrade-istiod` | Upgrade the Istio control plane release to the pinned (or given) chart version. | Yes | `./upgrade-istiod.sh --dry-run` |
| `upgrade-istio-gateway` | Upgrade the Istio ingress gateway release to the pinned (or given) chart version. | Yes | `./upgrade-istio-gateway.sh --dry-run` |

More: [docs/15-Istio-Installation.md](../../docs/15-Istio-Installation.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://istio.io/latest/docs/setup/install/helm/>
- <https://istio.io/latest/docs/setup/upgrade/helm/>
- <https://istio.io/latest/docs/releases/supported-releases/>
- <https://learn.microsoft.com/azure/aks/istio-about>
