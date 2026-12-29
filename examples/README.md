# Examples

Twenty-three worked examples, from "look at a cluster" to the complete security demonstration and an upgrade without downtime. Each folder has five steps that you run in order:

1. `01-check-prerequisites` - what the example needs (reads only)
2. `02-setup` - create it
3. `03-verify` - confirm it is in place (reads only)
4. `04-test` - exercise it
5. `05-cleanup` - remove what the example created, and only that

A step is a short list of toolkit scripts (`NN-name.steps`). The `.sh` and `.bat` files only start the shared runner in `_lib/`, so an example never repeats what a script does - and every line of an example can also be run by itself.

Options of every step: `--profile`, `--namespace`, `--context`, `--kubeconfig`, `--dry-run`, `--yes`, `--from NUMBER`, `--list`, `--help`.

Use a test cluster (Kind, Docker Desktop or a dedicated cluster). Never point the examples at production.

| Example | You learn | Needs |
|---|---|---|
| [01-cluster-health](01-cluster-health/README.md) | How to look at a cluster before you touch it: who you are connected to, whether the control plane answers, what is failing right now. | kubectl, a kubeconfig that can reach a cluster |
| [02-simple-deployment](02-simple-deployment/README.md) | How a Deployment keeps pods running, how a Service gives them one stable address, and how scaling and restarting work. | kubectl, Docker, a local cluster (Kind or Docker Desktop) |
| [03-service-networking](03-service-networking/README.md) | How pods find each other by name, how to test a connection from inside the cluster, and how a network policy closes doors. | kubectl, the Deployment of example 02 (or any Service named hello-web) |
| [04-java-application](04-java-application/README.md) | How the toolkit builds a container image, installs it with the Helm chart, and checks health, readiness and logs. | kubectl, helm, Docker |
| [05-istio-installation](05-istio-installation/README.md) | How to install the service mesh in three parts - base, control plane, ingress gateway - and how to check each part. | kubectl, helm, cluster administrator rights |
| [06-istio-routing](06-istio-routing/README.md) | How a request from outside reaches the right application: Gateway, host names, paths and routes. | Istio (example 05), the application of example 04 |
| [07-istio-mtls](07-istio-mtls/README.md) | How sidecars prove who they are to each other, how to switch from PERMISSIVE to STRICT safely, and how to prove that plain text is refused. | Istio (example 05), an application with sidecars in the namespace (example 06) |
| [08-postgresql](08-postgresql/README.md) | How to install a database whose password you never type on a command line, how to check it, and how to back it up. | kubectl, helm, a default StorageClass |
| [09-keycloak](09-keycloak/README.md) | How to install the identity provider on top of PostgreSQL and check its health, host name and discovery document. | PostgreSQL (example 08), helm |
| [10-keycloak-realm](10-keycloak-realm/README.md) | How realm, roles, groups, clients and users are created from a chart - repeatable, without resetting passwords or client secrets on every run. | Keycloak (example 09) |
| [11-java-oidc](11-java-oidc/README.md) | How a Spring Boot resource server validates a JWT - signature, issuer, audience, expiry - and answers 401 or 403 instead of redirecting. | the realm (example 10), Docker |
| [12-single-sign-on](12-single-sign-on/README.md) | The whole browser journey: public home page, redirect to Keycloak, sign-in with PKCE, a second application without a second password, logout everywhere. | Istio with routing (examples 05 and 06), the realm (example 10), Docker |
| [13-role-based-access](13-role-based-access/README.md) | How roles from Keycloak become permissions in the API, and how to prove the whole role table - not just one happy case. | single sign-on (example 12) |
| [14-service-to-service](14-service-to-service/README.md) | How a service without a user gets its own token from Keycloak, calls the API with it, and is limited to exactly what its service roles allow. | the API of example 11, the realm (example 10) |
| [15-java-mtls](15-java-mtls/README.md) | How two Spring Boot applications prove their identity to each other with their own certificates - and how wrong certificates are refused. | kubectl, helm, Docker, openssl |
| [16-keda-autoscaling](16-keda-autoscaling/README.md) | How KEDA scales a Deployment from a signal (CPU, a queue, a Prometheus query), down to zero and back, and how to watch it happen. | kubectl, helm, optional: the API of example 11 (adds a second scaling rule) |
| [17-prometheus-monitoring](17-prometheus-monitoring/README.md) | How metrics are collected from the applications, how to ask Prometheus a question, and how dashboards are loaded. | kubectl, helm, an application with metrics (example 04 or 11) |
| [18-troubleshooting](18-troubleshooting/README.md) | How to go from "it does not work" to a cause: the error catalog, the diagnose scripts, and a support bundle without secrets. | kubectl, any namespace with workloads |
| [19-backup-restore](19-backup-restore/README.md) | How to save the configuration of a namespace without its secrets, check the backup, and restore from it. | kubectl, a namespace with workloads |
| [20-azure-aks](20-azure-aks/README.md) | How to sign in, get credentials, check what AKS already manages (Istio, KEDA), and use Azure Container Registry - without creating paid resources. | Azure CLI (az), kubelogin, an existing AKS cluster and resource group |
| [21-airgap](21-airgap/README.md) | How to list, download, checksum and verify everything an installation needs, so that it can be carried into a network without internet access. | helm, Docker (for images), internet access for the download half |
| [22-complete-security-demo](22-complete-security-demo/README.md) | Everything together in 36 steps: PostgreSQL, Istio, Keycloak, the realm, five Java applications, single sign-on, roles, service accounts, and optionally mutual TLS, KEDA and monitoring. | kubectl, helm, Docker, about 8 GB of free memory in the cluster |
| [23-image-upgrade](23-image-upgrade/README.md) | How one list holds the image version of every service, how a new version is started next to the old one and tested before any user reaches it, how Istio moves the requests over step by step - and how to go back. | kubectl, helm, Istio and the routes (examples 05 and 06), java-api-server from example 04 or 11, with two pods, a second image version 1.0.1 that the cluster can pull: build it (build-java-docker-image) or give the running build a second tag (tag-docker-image), then load-java-image-kind or push-java-docker-image, a test pod (deploy-curl-test-pod; with STRICT mutual TLS deploy-mesh-test-pod and --from-pod tk-mesh-test) |

The examples build on each other in this order: 01 to 04 need only a cluster; 05 to 07 add Istio; 08 to 10 add PostgreSQL and Keycloak; 11 to 15 add the Java applications and their security; 16 and 17 add autoscaling and monitoring; 18 to 21 are independent; 22 does everything at once.

Guided exercises with questions and answers: [docs/45-Hands-On-Labs.md](../docs/45-Hands-On-Labs.md).
