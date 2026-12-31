# School Store Kubernetes lab

A hands-on lab that runs on your laptop. You build a small Kubernetes cluster with kind, add Istio, run a tiny Java app, and then practice the jobs a support engineer does every week:

- place pods on the right nodes with **node affinity**, and change that safely
- **upgrade** an app from Java 17 to 21 to 25 with a canary, a **hot backup** and an instant **rollback** (Istio VirtualService)
- change **settings** and node **labels**, and empty a node for maintenance
- **find and fix security problems** with scanners, one check script and one fix script per problem

Everything is explained with two everyday pictures: a **school** and a **grocery store**.

Every script does **one task** and says so in its first lines. Read a script before you run it. They are short on purpose.

## What you need

| Tool | Why |
|---|---|
| Docker (about 8 GB of memory for it) | runs the cluster nodes and builds the images |
| kind | builds the practice cluster |
| kubectl | talks to the cluster |
| istioctl (Istio 1.22 or newer) | installs Istio |
| curl | sends test requests |

macOS and Linux work as they are. On Windows use WSL 2. `scripts/01-check-tools.sh` checks all of this and tells you where to get anything that is missing.

## Quick start

```bash
cd scripts
./01-check-tools.sh
./02-create-cluster.sh
./03-label-nodes.sh
# ...and so on, in number order
```

Or let the bus stop at every station for you: `./run-all-steps.sh` (press Enter between steps).

The full walk-through is in `docs/tutorial.html` (open it in a browser) and in the Word guide in `docs/`.

## Safety first

Every script that changes the cluster first checks that `kubectl` points at the practice cluster (`kind-school`). If it points anywhere else, the script stops. The security lab deploys something insecure on purpose; that check is what keeps it away from a real cluster.

## What is in the box

```
app/        the tiny Java app (SchoolStore.java), a door-knock test tool (Knock.java), one Dockerfile
k8s/        the cluster, namespace, Service, Deployment template (with node affinity) and Istio routing
scripts/    the main lab: steps 01 to 25
security/   the security lab: an insecure app, scanners, 11 check scripts and 11 fix scripts
examples/   20 small example configs, and a recipe for making more
docs/       the one-page tutorial and the Word guide
generated/  (appears when you run the lab) the exact YAML each script applied
backups/    (appears when you run the lab) a copy of each object, saved before it was changed
```

## The main lab: `scripts/`

| Step | Script | Its one task |
|---|---|---|
| 01 | `01-check-tools.sh` | Check that the tools are installed. Changes nothing. |
| 02 | `02-create-cluster.sh` | Create the kind cluster: 1 control plane, 3 workers. |
| 03 | `03-label-nodes.sh` | Label the workers (`pool`, `speed`). |
| 04 | `04-install-istio.sh` | Install Istio. |
| 05 | `05-create-namespace.sh` | Create the `school` namespace with sidecar injection. |
| 06 | `06-build-images.sh` | Build the app image on Java 17, 21 and 25. |
| 07 | `07-load-images.sh` | Load the three images into the cluster. |
| 08 | `08-deploy-java17.sh` | Deploy the Java 17 version (with node affinity). |
| 09 | `09-apply-routing.sh` | Create Gateway, DestinationRule and VirtualService (100% to Java 17). |
| 10 | `10-test-traffic.sh [count]` | Send test requests and count which version answered. Changes nothing. |
| 11 | `11-deploy-java21.sh` | Deploy Java 21 beside Java 17, with 0% of traffic. |
| 12 | `12-canary-java21.sh [percent]` | Send a share of traffic to Java 21 (default 10). |
| 13 | `13-promote-java21.sh` | 100% to Java 21. Java 17 stays as the hot backup. |
| 14 | `14-retire-java17.sh` | Remove Java 17 (refuses if it still gets traffic). |
| 15 | `15-deploy-java25.sh` | Deploy Java 25 beside Java 21, with 0% of traffic. |
| 16 | `16-canary-java25.sh [percent]` | Send a share of traffic to Java 25 (default 10). |
| 17 | `17-promote-java25.sh` | 100% to Java 25. Java 21 stays as the hot backup. |
| 18 | `18-rollback-to-java21.sh` | Roll back: 100% to Java 21, in seconds. |
| 19 | `19-show-placement.sh` | Show nodes, labels, pods and the traffic split. Changes nothing. |
| 20 | `20-change-node-labels.sh [node] [pool]` | Change the `pool` label on one node. |
| 21 | `21-change-node-affinity.sh [java] [pool]` | Change a Deployment's required node affinity and move its pods safely. |
| 22 | `22-drain-node.sh [node]` | Cordon and drain one node. |
| 23 | `23-uncordon-node.sh [node]` | Reopen the node. |
| 24 | `24-change-config.sh [special] [java]` | Change a setting with a new, versioned ConfigMap. |
| 25 | `25-undo-last-change.sh [java]` | Undo the last change to one Deployment. |
| 99 | `99-cleanup.sh` | Delete the cluster. |

Helpers: `open-front-door.sh` (visit the app in a browser), `run-all-steps.sh` (steps 01 to 18 in order), `lib.sh` (shared settings and functions).

## The security lab: `security/`

Run it after the main lab is up (at least through step 09).

| Script | Its one task |
|---|---|
| `30-deploy-insecure-app.sh` | Deploy the Messy Store: an app that is insecure on purpose. |
| `31-deploy-visitors.sh` | Deploy two test pods that knock on doors. |
| `32-pull-scanners.sh` | Download the scanner images (exact versions). |
| `33-knock-on-doors.sh` | Show which apps the visitors can reach. Changes nothing. |
| `40-scan-yaml-kube-linter.sh [folder]` | Scan YAML files with kube-linter. |
| `41-scan-yaml-trivy.sh [folder]` | Scan YAML files with Trivy. |
| `42-scan-images-trivy.sh [java...]` | Scan the app images for known vulnerabilities. |
| `43-scan-cluster-kubescape.sh [framework]` | Scan the running cluster with kubescape. |
| `44-scan-nodes-kube-bench.sh [node]` | Check one node against the CIS Benchmark. |
| `45-scan-pod-security.sh [namespace]` | Dry-run the built-in Pod Security Standards. |
| `50-check-all.sh` | The report card: run every check, print a score. |
| `check-01` to `check-11` | One check per problem. Exit code 0 = pass, 1 = fail. Changes nothing. |
| `fix-01` to `fix-11` | One fix per problem. Each runs its check again afterwards. |
| `check-template.sh` | Copy this to write your own check. |
| `99-remove-security-lab.sh` | Remove everything the security lab created. |

The eleven problems: runs as root, too much power, hostPath mount, plain-text password, over-powered service account, no resource limits, `latest` image tag, no network policy, no pod security rules, no strict mTLS, no authorization policy.

A good first session:

```bash
cd security
./30-deploy-insecure-app.sh
./31-deploy-visitors.sh
./50-check-all.sh              # 0 of 11
./45-scan-pod-security.sh      # Kubernetes itself lists what is wrong
./check-01-runs-as-root.sh     # read why it matters
./fix-01-runs-as-root.sh       # fix it, and see the check pass
```

## Example configs

`examples/` has 20 small, commented files (node affinity, Istio traffic, security) and a README with a five-move recipe for making your own: copy, change, rehearse, apply, check.

## How this was checked

- The Java app was compiled and run on Java 17, 21 and 25.
- Every script passes `bash -n` and `shellcheck`.
- All scripts were run from start to finish against a real Kubernetes 1.37 control plane (API server, scheduler, controllers) with the Istio 1.32 resource definitions installed. That exercised the real behaviour of node affinity and scheduling, rolling updates, drain and disruption budgets, rollout undo, strategic-merge patches, RBAC, and Pod Security admission, and it validated every YAML file in this folder.
- **Not exercised for real:** building and loading the Docker images, the kind cluster itself, the Istio data plane (the actual traffic split, mTLS and authorization decisions), and the four third-party scanners. Those need Docker and image registries, which the build environment did not have, so stand-ins were used. If one of those steps misbehaves on your machine, the script's own error message is the place to start.

## Changing things

All names and settings live in one place: the top of `scripts/lib.sh` (and `security/lib-security.sh` for scanner versions). To pick the Kubernetes version kind uses: `KIND_NODE_IMAGE=kindest/node:<version> ./02-create-cluster.sh`.
