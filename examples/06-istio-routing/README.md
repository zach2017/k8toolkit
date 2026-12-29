# Example 06: Route traffic through the Istio gateway

## What you will learn

How a request from outside reaches the right application: Gateway, host names, paths and routes.

## Picture it

**In a grocery store:** At the entrance a greeter reads your shopping list and sends you to the right aisle: bread to the bakery, "/api" to the service desk.

**In a school:** The receptionist reads the visitor slip and sends the visitor to the right room; nobody wanders the corridors.

## What you need

- Istio (example 05)
- the application of example 04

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
| `verify-istio-gateway` | Verify stage 3 - the ingress gateway pods are ready and the Service has an address. |
| `check-cluster-access` | Check that the cluster answers, who you are signed in as, and that basic reads work. |

### Set up (`02-setup`)

| Script | What it does |
|---|---|
| `enable-sidecar-injection` | Label a namespace so that new pods in it get an Istio sidecar. |
| `install-gateway-config` | Install the shared Gateway (hosts, HTTPS with the TLS Secret, HTTP to HTTPS redirect) with the toolkit's Helm chart. |
| `install-istio-routing` | Install the routes of the demonstration applications (one VirtualService per host) with the toolkit's Helm chart. |

### Verify (`03-verify`)

| Script | What it does |
|---|---|
| `get-istio-gateways` | List Istio Gateways with pod selector, listeners, hosts and TLS Secret. |
| `get-virtual-services` | List VirtualServices with hosts, gateways, destinations (with weights) and timeouts. |
| `check-gateway-routes` | Check that every VirtualService points to a gateway that exists and that serves the route's hosts. |
| `check-route-conflicts` | Find competing routing configuration - hosts claimed by several VirtualServices, or served by both routing APIs. |

### Test (`04-test`)

| Script | What it does |
|---|---|
| `check-gateway-listeners` | Check that the ingress gateway can serve its Gateways - pods ready, ports exposed, TLS Secrets present. |
| `check-gateway-backends` | Check that every route destination is a Service that exists and has ready endpoints. |
| `analyze-istio` | Run Istio's configuration analyzer to find mistakes in routing and security resources. |

### Clean up (`05-cleanup`)

| Script | What it does |
|---|---|
| `uninstall-istio-routing` | Remove the route release of the demonstration applications. |
| `uninstall-gateway-config` | Remove the shared Gateway release (the gateway pods and the TLS Secret are kept). |

The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).

## What you should see

One Gateway and the VirtualServices of the demonstration exist; every route points at an existing Service, and no two routes claim the same host and path.

## If something goes wrong

| Run this | It tells you |
|---|---|
| `diagnose-ingress-gateway` | Diagnose the Istio ingress gateway - its pods and address, the Gateway objects, routes, backends and TLS Secrets. |
| `diagnose-404` | Diagnose an HTTP 404 (Not Found) answer. |
| `diagnose-503` | Diagnose an HTTP 503 (Service Unavailable) answer - no healthy backend could be reached. |

More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and [docs/34-Common-Errors.md](../../docs/34-Common-Errors.md).

## Clean up

`05-cleanup` removes what this example created, and only that. It deletes things, so it asks for a clear yes:

```bash
./05-cleanup.sh --profile kind --namespace demo --dry-run   # look first
./05-cleanup.sh --profile kind --namespace demo --yes       # then delete
```

Every cleanup line is optional: a part that was never created is skipped with a note. The namespace itself and anything you created by hand are left alone.

## Read more

- [docs/16-Istio-Routing.md](../../docs/16-Istio-Routing.md)
- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) - the same examples as guided exercises
- [SCRIPT-INDEX.html](../../SCRIPT-INDEX.html) - every script, searchable offline
