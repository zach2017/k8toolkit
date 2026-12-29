# Example 05: Install Istio

## What you will learn

How to install the service mesh in three parts - base, control plane, ingress gateway - and how to check each part.

## Picture it

**In a grocery store:** The store hires a security and logistics team (Istio): a head office (istiod), a guard for every department (sidecars) and one staffed front entrance (the gateway).

**In a school:** The school gets hall monitors: an office that plans them (istiod), one monitor per classroom door (sidecar) and a reception desk at the main entrance (gateway).

## What you need

- kubectl
- helm
- cluster administrator rights

Use a test cluster. The examples create and delete things in the namespace you name; never point them at production.

## The five steps

Run them in order, from this folder. Every step accepts `--profile`, `--namespace`, `--context`, `--dry-run` and `--help`.

| Step | Linux and macOS | Windows |
|---|---|---|
| Check what the example needs | `./01-check-prerequisites.sh --profile kind --namespace demo` | `01-check-prerequisites.bat --profile kind --namespace demo` |
| Set up | `./02-setup.sh --profile kind --namespace demo` | `02-setup.bat --profile kind --namespace demo` |
| Verify | `./03-verify.sh --profile kind --namespace demo` | `03-verify.bat --profile kind --namespace demo` |
| Test | `./04-test.sh --profile kind --namespace demo` | `04-test.bat --profile kind --namespace demo` |
| Clean up | `./05-cleanup.sh --profile kind --namespace demo --yes` | `05-cleanup.bat --profile kind --namespace demo --yes` |

Preview first: add `--dry-run` to the setup and cleanup steps. Scripts that only read run normally in a dry run; scripts that change something show what they would do.

If a step stops, read the message, fix the cause, and continue where it stopped: `./02-setup.sh --from 3`.

## What every step runs

An example is only a list. Each line is one script of the toolkit that you can also run by itself.

### Check what the example needs (`01-check-prerequisites`)

| Script | What it does |
|---|---|
| `check-prerequisites` | Check the required tools, their versions and (optionally) access to the cluster. |
| `check-istio-prerequisites` | Check that this cluster and this computer are ready for a self-managed Istio installation. |
| `detect-istio-installation` | Find out whether Istio is installed, by whom (Helm or the AKS add-on) and in which mode. |

### Set up (`02-setup`)

| Script | What it does |
|---|---|
| `install-istio-base` | Stage 1 of the Istio installation: install the base chart (CRDs and cluster-wide resources). |
| `install-istiod` | Stage 2 of the Istio installation: install the control plane (istiod). |
| `install-istio-gateway` | Stage 3 of the Istio installation: install the ingress gateway (the front door of the mesh). |

### Verify (`03-verify`)

| Script | What it does |
|---|---|
| `verify-istio-base` | Verify stage 1 - the Istio base release is deployed and every Istio CRD is established. |
| `verify-istiod` | Verify stage 2 - istiod is running, its Service has endpoints and its admission webhooks exist. |
| `verify-istio-gateway` | Verify stage 3 - the ingress gateway pods are ready and the Service has an address. |

### Test (`04-test`)

| Script | What it does |
|---|---|
| `get-istio-status` | Show a one-page health summary of the mesh - control plane, gateways, CRDs, injection and proxies. |
| `get-ingress-gateway-status` | Show the ingress gateway pods, Service address, ports and the Gateway resources bound to it. |
| `analyze-istio` | Run Istio's configuration analyzer to find mistakes in routing and security resources. |

### Clean up (`05-cleanup`)

| Script | What it does |
|---|---|
| `uninstall-istio-gateway` | Remove the ingress gateway release (the Gateway resources and routes are kept). |
| `uninstall-istiod` | Remove the Istio control plane release (running sidecars keep their last configuration). |
| `uninstall-istio-base` | Remove the Istio base release. The CRDs (and with them all Istio resources) are kept unless --delete-crds is given. |

The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).

## What you should see

Three Helm releases (istio-base, istiod, istio-ingressgateway) are deployed and their pods are ready.

## If something goes wrong

| Run this | It tells you |
|---|---|
| `diagnose-istio` | Diagnose the service mesh - control plane, injection, gateways, and whether the proxies have current configuration. |
| `diagnose-istio-gateway` | Diagnose the Istio ingress gateway - its pods and address, the Gateway objects, routes, backends and TLS Secrets. |
| `get-istio-errors` | Collect the signs of trouble in the mesh - unready components, warning events and known errors in the istiod log. |

More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and [docs/34-Common-Errors.md](../../docs/34-Common-Errors.md).

## Clean up

`05-cleanup` removes what this example created, and only that. It deletes things, so it asks for a clear yes:

```bash
./05-cleanup.sh --profile kind --namespace demo --dry-run   # look first
./05-cleanup.sh --profile kind --namespace demo --yes       # then delete
```

Every cleanup line is optional: a part that was never created is skipped with a note. The namespace itself and anything you created by hand are left alone.

## Read more

- [docs/15-Istio-Installation.md](../../docs/15-Istio-Installation.md)
- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) - the same examples as guided exercises
- [SCRIPT-INDEX.html](../../SCRIPT-INDEX.html) - every script, searchable offline
