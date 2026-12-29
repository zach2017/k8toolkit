# Image List and Upgrades

> One list of the image versions in use, and one safe way to change a version: the new version starts next to the old one, is tested, gets the requests step by step - and there is always a way back.

This guide has 18 parts, always in the same order. New to the topic? Read parts 1 to 6. In a hurry? Go to part 10.

| | | |
|---|---|---|
| [1. What it is](#1-what-it-is) | [2. Why it matters](#2-why-it-matters) | [3. How it works](#3-how-it-works) |
| [4. Grocery store analogy](#4-grocery-store-analogy) | [5. School analogy](#5-school-analogy) | [6. Architecture diagram](#6-architecture-diagram) |
| [7. Prerequisites](#7-prerequisites) | [8. Installation steps](#8-installation-steps) | [9. Configuration](#9-configuration) |
| [10. Commands](#10-commands) | [11. Explanation of every command](#11-explanation-of-every-command) | [12. Expected output](#12-expected-output) |
| [13. Verification](#13-verification) | [14. Common mistakes](#14-common-mistakes) | [15. Troubleshooting](#15-troubleshooting) |
| [16. Security considerations](#16-security-considerations) | [17. Cleanup](#17-cleanup) | [18. Official links](#18-official-links) |

## 1. What it is

Every service runs from a **container image**, and every image has a **version** (its tag, for example `1.0.0`). This guide is about two things.

**The image list.** One file, `config/images.yaml`, says which version every service runs. It is the one place to look, and the one place that changes when a version changes.

**The upgrade.** One command, `upgrade-image`, brings a service to a new version without downtime. It starts the new version next to the running one, tests it, lets Istio move the requests over in steps, and goes back by itself when something is wrong.

## 2. Why it matters

Without a list, the answer to "which version is live?" is spread over many commands and many heads. With a list, it is one line - and `compare-images` tells you whether the cluster agrees with it.

A plain upgrade replaces the running version. If the new version is broken, users notice first. Here the new version must prove itself **before** it gets a single user, then with a small share of the requests, and the old version stays ready the whole time.

Going back must be easy, because it is needed at the worst moment. While an upgrade is running, going back is one command and takes seconds: the old version never stopped.

## 3. How it works

**The list.** An entry in `config/images.yaml` has the image (`repository`), the version in use (`current`), the version before (`previous`) and how to roll out (`strategy`, `steps`). `list-images` shows the entries together with the versions the platform itself is pinned to (Keycloak, PostgreSQL, the Istio and KEDA charts ...), which live in `config/versions.yaml`. So no version is written in two places.

**Two lanes.** During an upgrade a service has two lanes. The **main lane** is the Deployment and Service with the name of the service; it runs the version in use. The **new lane** is a second copy called NAME-candidate with the new version. The pods of the new lane are **not** behind the Service of the main lane. So a caller that nobody told about the new lane can never reach it by accident.

**Step 1 - start.** `start-image-upgrade` installs the new lane as its own Helm release. It copies every setting of the running release and changes only the image version. It starts at least two pods, on different nodes when the cluster has them, and waits until they are Ready. No request goes there yet.

**Step 2 - test.** `test-image-candidate` looks at the new lane before any user does: every pod Ready, no container restarted, the health address answers 200, and a harmless "smoke" request gets the same HTTP status from the new version as from the current one. The test requests come from a test pod inside the cluster and go straight to the new lane.

**Step 3 - move the requests.** `shift-image-traffic` tells Istio to send a share of the requests to the new lane: first 10 of 100, then 50, then all. After every step it waits and looks at the new lane again. At the first problem it sends every request back to the main lane and stops. Istio keeps the shares in **VirtualServices**; the script changes the weights there.

**Step 4 - make it permanent.** `promote-image-upgrade` upgrades the main lane to the new version while all requests are on the new lane, moves the requests back to the main lane, waits a moment, removes the new lane and writes the new version into the image list (`current`), with the old one as `previous`.

**One command.** `upgrade-image` runs the check and the four steps in order. Each step is also a script of its own, so you can drive by hand and stop where you like.

**Which routes are changed.** Requests reach a service on two ways: from outside through the **gateway**, and from other pods **inside the mesh**. Istio applies a route where the request starts - at the gateway, or at the sidecar of the calling pod. So the script changes every plain route to the service that it finds, in all namespaces. If no route for callers inside the mesh exists, it writes one (called NAME-lanes) and removes it at the end. A route with subsets or with several destinations is left alone and named in a warning.

**Canary or blue-green.** Steps like `10,50,100` are a **canary**: a small share goes first, as a test bird goes first into the mine. One step `100` is **blue-green**: everything switches at once, after the tests. A share is a share of requests, not of users. A user whose session lives in one pod should not jump between two versions, so `java-web-client` and `java-admin` switch in one step.

**High availability.** No pod of the version in use is stopped before the new version has taken over. Each lane has at least two pods, spread over the nodes, and a PodDisruptionBudget, so that node maintenance cannot take all of them at once. Pods are replaced "new one first, then the old one goes".

**Going back.** While the new lane exists, `rollback-image-upgrade` puts every route back to the main lane at once and then removes the new lane. The main lane was never changed, so this takes seconds. After `promote-image-upgrade` the old version is gone; the same script then rolls the previous version out again with the same safe process. `upgrade-image --hold` stops before step 4, so that the fast way back stays open as long as you want.

**A look before going back.** Requests are only sent back to a lane that can answer them. Before a script moves requests to the main lane it counts the Ready pods there. If there is none - somebody or an autoscaler scaled the main lane to zero - while the new lane still answers, the script stops with exit code 15 and changes nothing, because every request would fail. Start the main lane (`scale-deployment`, or its autoscaler) and run the script again. `--force` on `rollback-image-upgrade` and `set-image-traffic` sends the requests back anyway, for the rare case that the new version must not get another request, whatever the cost.

**Services with an autoscaler.** An autoscaler (a HorizontalPodAutoscaler, or KEDA, which makes one for every ScaledObject) sets the number of pods of the main lane by its load. During an upgrade that has two effects. The new lane is not autoscaled: it keeps the pods it started with (as many as the main lane had at that moment, at least two, or `--replicas`). And while the new lane takes the requests, the main lane has none, so its autoscaler makes it smaller; when the requests come back - at the end, or when you go back - it has to grow again first. `check-image-upgrade-prerequisites` names such an autoscaler in a warning. For the time of the upgrade hold the size: `pause-scaled-object`, afterwards `resume-scaled-object`, or a higher minimum for a plain autoscaler (`update-hpa`). Short upgrades of a service with a steady load need nothing; a long `--hold` does.

**Services without requests to move.** Some services have no HTTP requests that Istio could split: a program that only calls others, or a server whose TLS connection passes through the mesh unread. Their entry says `strategy: rolling`. `upgrade-image` then lets Kubernetes replace the pods one by one, and Helm puts the old version back when the new pods do not become Ready.

**What this does not do.** It does not build or push images, and it does not undo database changes. A new version that changes the database must still work with the old one for a while - no route can fix that.

**How far it was tested.** The scripts were run from end to end against the Kubernetes API of a simulated cluster with the real Istio resource definitions: lanes, tests, route changes, promotion and rollback, in Bash and in PowerShell. No Istio proxy carried requests there. Before you rely on it, run `run-image-upgrade-tests` on a test cluster with your own mesh.

## 4. Grocery store analogy

The store wants new till software. It does not switch every till at once.

It opens **one extra checkout lane** with the new software, right next to the old lanes. First a staff member takes a basket through it. Then the person at the entrance sends one of ten customers there, then half, then all - and the manager watches after every change.

If the new till misbehaves, everybody is sent back to the old lanes. They never closed, so nobody waits. Only when the new lane has proven itself are the other tills updated and the extra lane closed.

And the **stock book** in the office has one line for the till software: the version in use, and the one before.

## 5. School analogy

The school wants to use a new edition of a textbook. It does not hand it to every class at once.

It sets up **one extra classroom** with the new edition. First a teacher works through a lesson alone. Then one of ten pupils is sent to that room, then half, then all - and the head teacher looks in after every change.

If the new edition has mistakes, the pupils go back to the rooms with the old books. Those rooms were never cleared. Only when the new edition has proven itself do all rooms get it.

And the **book list** in the office has one line per subject: the edition in use, and the one before.

## 6. Architecture diagram

**Two lanes: the version in use and the version on trial**

```mermaid
flowchart LR
  U["User"] --> GW["Istio gateway"]
  C["Caller inside the mesh"] --> SC["Sidecar of the caller"]
  GW --> R{{"Route with shares (VirtualService)"}}
  SC --> R
  R -->|"90 of 100 requests"| S1
  R -->|"10 of 100 requests"| S2
  subgraph ML["Main lane: version in use"]
    S1["Service NAME"] --> P1["Pod 1.0.0"]
    S1 --> P2["Pod 1.0.0"]
  end
  subgraph NL["New lane: version on trial"]
    S2["Service NAME-candidate"] --> P3["Pod 1.0.1"]
    S2 --> P4["Pod 1.0.1"]
  end
  T["Test pod"] -->|"tests, before any user"| S2
```

**What upgrade-image does, step by step**

```mermaid
sequenceDiagram
  participant Y as You
  participant T as upgrade-image
  participant K as Helm and Kubernetes
  participant I as Istio routes
  participant L as Image list
  Y->>T: upgrade-image --name NAME --tag 1.0.1
  T->>K: Step 1 - start the new lane NAME-candidate
  K-->>T: its pods are Ready
  T->>K: Step 2 - test the new lane (pods, health, smoke request)
  K-->>T: all tests passed
  loop Step 3 - for every share, for example 10, 50, 100
    T->>I: send this share of the requests to the new lane
    T->>K: wait, then look at the new lane
    K-->>T: healthy
  end
  T->>K: Step 4 - upgrade the main release to 1.0.1
  T->>I: all requests back to the main lane
  T->>K: remove the new lane
  T->>L: current is 1.0.1, previous is 1.0.0
  T-->>Y: Done
  Note over T,I: A failed test or an unhealthy lane sends every request back to the main lane
```

**Where an upgrade can stand, and the way back from each place**

```mermaid
stateDiagram-v2
  [*] --> OneLane
  OneLane: One lane. Version 1.0.0 serves everybody
  TwoLanes: Two lanes. The new version runs and gets no requests
  Moving: Requests move to the new lane in steps
  Held: All requests on the new lane. The old version still runs
  Finished: One lane. Version 1.0.1 serves everybody
  OneLane --> TwoLanes: start-image-upgrade
  TwoLanes --> Moving: test-image-candidate, then shift-image-traffic
  Moving --> Held: last step reached
  Held --> Finished: promote-image-upgrade
  TwoLanes --> OneLane: rollback-image-upgrade
  Moving --> OneLane: unhealthy, or rollback-image-upgrade
  Held --> OneLane: rollback-image-upgrade, in seconds
  Finished --> OneLane: rollback-image-upgrade rolls the previous version out again
  Finished --> [*]
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- `kubectl` and `helm`.
- The service was installed with the chart `helm/java-application` (every `deploy-java-*` script uses it).
- Istio with sidecars, and the routes of the service (see the Istio guides). Not needed for services with `strategy: rolling`.
- A test pod inside the cluster: `deploy-curl-test-pod`, or in a mesh with STRICT mutual TLS `deploy-mesh-test-pod`.
- The new image is reachable for the cluster (`load-java-image-kind` on Kind, `push-java-docker-image` with a registry).
- Room for twice the pods of the service while an upgrade runs.
- Optional: Prometheus, so that the share of failed requests is watched too.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. See what the list says: `list-images`.
2. See what the cluster runs: `get-running-images`, and both side by side: `compare-images`.
3. Check one service: `check-image-upgrade-prerequisites` with `--name java-api-server`.
4. Look before you change anything: `upgrade-image` with `--name java-api-server --tag 1.0.1 --dry-run`.
5. Upgrade: `upgrade-image` with `--name java-api-server --tag 1.0.1`. In a second terminal `get-image-upgrade-status` shows the lanes and the shares.
6. Changed your mind, or something looks wrong: `rollback-image-upgrade` with `--name java-api-server`.
7. Afterwards `compare-images` says SAME again, and `list-images` shows the new version with the old one as PREVIOUS. Commit `config/images.yaml` to version control.
8. To drive by hand instead: `start-image-upgrade`, `test-image-candidate`, `shift-image-traffic` (or `set-image-traffic` for one share), `promote-image-upgrade`.
9. Once, on a test cluster, prove the whole thing with your own mesh: `run-image-upgrade-tests`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `IMAGE_LIST_FILE` | `(empty)` | The image list to use. Empty means `config/images.yaml`. Useful when each environment keeps its own list. |
| `REGISTRY_HOST` | `(empty)` | Registry that is put in front of image names without a registry. |
| `DEMO_NAMESPACE` | `demo` | Namespace of entries that say `namespace: DEMO_NAMESPACE`. |
| `TEST_POD_NAME` | `tk-curl-test` | Test pod that sends the health and smoke requests. |
| `PROMETHEUS_URL` | `(empty)` | Prometheus address for the share of failed requests. Empty means the service proxy of the cluster. |
| `DEFAULT_TIMEOUT` | `300` | How long Helm waits for the pods of a lane to become Ready. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Show the global image list - every service with its current and previous version, and every image and chart version the platform is pinned to | `./scripts/49-image-upgrades/list-images.sh` | `scripts\49-image-upgrades\list-images.bat` |
| List every container image that pods run right now, per workload - in all namespaces, or in one | `./scripts/49-image-upgrades/get-running-images.sh` | `scripts\49-image-upgrades\get-running-images.bat` |
| Compare the image list with the cluster - does every service run the version the list says? | `./scripts/49-image-upgrades/compare-images.sh` | `scripts\49-image-upgrades\compare-images.bat` |
| Write a version into the image list without rolling anything out (for example after a deployment made in another way) | `./scripts/49-image-upgrades/set-image-version.sh --name java-api-server --tag 1.0.1 --dry-run` | `scripts\49-image-upgrades\set-image-version.bat --name java-api-server --tag 1.0.1 --dry-run` |
| Check that a service can be upgraded with two lanes - list entry, running Helm release, Istio, routes, test pod and room for high availability | `./scripts/49-image-upgrades/check-image-upgrade-prerequisites.sh --name java-api-server` | `scripts\49-image-upgrades\check-image-upgrade-prerequisites.bat --name java-api-server` |
| Upgrade one service to a new image version in one command - new version next to the old one, tests, requests moved with Istio, made permanent - and back by itself when a check fails | `./scripts/49-image-upgrades/upgrade-image.sh --name java-api-server --tag 1.0.1 --dry-run` | `scripts\49-image-upgrades\upgrade-image.bat --name java-api-server --tag 1.0.1 --dry-run` |
| Go back to the version before - in seconds while an upgrade is in progress, and by rolling out the previous version again after it was finished | `./scripts/49-image-upgrades/rollback-image-upgrade.sh --name java-api-server --dry-run` | `scripts\49-image-upgrades\rollback-image-upgrade.bat --name java-api-server --dry-run` |
| Show where an upgrade stands - the version of each lane, ready pods, the share of requests on every route and the health of the new version | `./scripts/49-image-upgrades/get-image-upgrade-status.sh --name java-api-server` | `scripts\49-image-upgrades\get-image-upgrade-status.bat --name java-api-server` |
| Start the new version of a service next to the running one (step 1 of an upgrade) - it gets no requests yet | `./scripts/49-image-upgrades/start-image-upgrade.sh --name java-api-server --tag 1.0.1 --dry-run` | `scripts\49-image-upgrades\start-image-upgrade.bat --name java-api-server --tag 1.0.1 --dry-run` |
| Test the new version of a service before it gets any requests (step 2 of an upgrade) - pods, restarts, health endpoint and a smoke request | `./scripts/49-image-upgrades/test-image-candidate.sh --name java-api-server` | `scripts\49-image-upgrades\test-image-candidate.bat --name java-api-server` |
| Move the requests to the new version step by step (step 3 of an upgrade), watch its health after every step, and go back by itself when it is unhealthy | `./scripts/49-image-upgrades/shift-image-traffic.sh --name java-api-server --dry-run` | `scripts\49-image-upgrades\shift-image-traffic.bat --name java-api-server --dry-run` |
| Send a share of the requests for a service to its new version and the rest to the current one - on every Istio route to the service | `./scripts/49-image-upgrades/set-image-traffic.sh --name java-api-server --percent 10 --dry-run` | `scripts\49-image-upgrades\set-image-traffic.bat --name java-api-server --percent 10 --dry-run` |
| Make the new version the current one (step 4 of an upgrade) - all requests go to it, the main release is upgraded, the extra lane is removed and the image list is updated | `./scripts/49-image-upgrades/promote-image-upgrade.sh --name java-api-server --dry-run` | `scripts\49-image-upgrades\promote-image-upgrade.bat --name java-api-server --dry-run` |
| Test the image upgrade from end to end on a TEST cluster - upgrade a service with two lanes, go back in the middle, upgrade completely and return to the first version | `./scripts/42-testing/run-image-upgrade-tests.sh --namespace demo --tag 1.0.1 --dry-run` | `scripts\42-testing\run-image-upgrade-tests.bat --namespace demo --tag 1.0.1 --dry-run` |

## 11. Explanation of every command

### `list-images`

Show the global image list - every service with its current and previous version, and every image and chart version the platform is pinned to.

The image list is the stock book of the store: one line per product, with the version that stands on the shelf now and the one that stood there before. This script reads the stock book aloud. It does not look at the shelves - compare-images does that.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `No tool is started. The script reads config/images.yaml (or --image-list) and config/versions.yaml.`
- **Another example:** `./scripts/49-image-upgrades/list-images.sh --kind application`

### `get-running-images`

List every container image that pods run right now, per workload - in all namespaces, or in one.

This script walks along every shelf of the store and writes down what really stands there - every product, in every aisle. The stock book (list-images) says what should be there; this is what is there.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pods --all-namespaces -o go-template=<workload, containers, images>   (with --namespace: only that namespace)`
- **Another example:** `./scripts/49-image-upgrades/get-running-images.sh --namespace demo`

### `compare-images`

Compare the image list with the cluster - does every service run the version the list says?

Stock-taking: the stock book says what should stand on the shelf, the shelf shows what stands there. This script lays both side by side and marks every line that differs.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `The image list (config/images.yaml or --image-list) is read; no tool is started for that.`
  - `kubectl get deployments --all-namespaces -o go-template=<name, containers, images>   (with --namespace: only that namespace)`
  - `kubectl get pods --all-namespaces -o go-template=<workload, containers, images>`
- **Another example:** `./scripts/49-image-upgrades/compare-images.sh --namespace demo`

### `set-image-version`

Write a version into the image list without rolling anything out (for example after a deployment made in another way).

Correcting one line in the stock book by hand. Nothing on the shelves moves: this script only writes down which version counts as the current one.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `No tool is started. The script rewrites one entry of config/images.yaml (or --image-list); every other line stays as it is.`
- **Another example:** `./scripts/49-image-upgrades/set-image-version.sh --name java-api-server --tag 1.0.1`

### `check-image-upgrade-prerequisites`

Check that a service can be upgraded with two lanes - list entry, running Helm release, Istio, routes, test pod and room for high availability.

Before a second checkout lane is opened, the manager checks a few things: is the lane on the plan, is there staff for it, do the signs at the entrance work, and is somebody free to try the new till first?

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployment <name> -o name`
  - `kubectl get deployment <name> -o go-template=<fields>`
  - `helm status <name> --namespace=<ns>`
  - `kubectl get crd virtualservices.networking.istio.io -o name`
  - `kubectl get pods --selector=app.kubernetes.io/instance=<name> -o go-template=<fields>`
  - `kubectl get service <name> -o go-template=<fields>`
  - ... and 1 more (see `--help`)
- **Another example:** `./scripts/49-image-upgrades/check-image-upgrade-prerequisites.sh --name java-api-server --from-pod tk-mesh-test`

### `upgrade-image`

Upgrade one service to a new image version in one command - new version next to the old one, tests, requests moved with Istio, made permanent - and back by itself when a check fails.

The store wants new till software. It does not switch every till at once. It opens one extra lane with the new software, lets a staff member try it, then sends one of ten customers there, then half, then all - and watches. If anything looks wrong, everybody goes back to the old lane, which never closed. Only when the new lane has proven itself are the other tills updated and the extra lane closed.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `toolkit script: check-image-upgrade-prerequisites --name <name> --namespace <ns> --from-pod <from-pod> [--image-list=<image-list>] [--skip-http-tests]`
  - `toolkit script: start-image-upgrade --name <name> --tag <tag> --namespace <ns> [--replicas=<replicas>] [--timeout=<timeout>] [--image-list=<image-list>]`
  - `toolkit script: test-image-candidate --name <name> --namespace <ns> --from-pod <from-pod> --max-time <max-time> [--image-list=<image-list>] [--skip-http-tests]`
  - `toolkit script: rollback-image-upgrade --name <name> --namespace <ns> --drain-seconds 0 [--image-list=<image-list>]`
  - `toolkit script: shift-image-traffic --name <name> --steps <steps> --pause <pause> --max-error-rate <max-error-rate> --namespace <ns> [--image-list=<image-list>]`
  - `toolkit script: rollback-image-upgrade --name <name> --namespace <ns> --drain-seconds <drain-seconds> [--image-list=<image-list>]`
  - ... and 1 more (see `--help`)
- **Another example:** `./scripts/49-image-upgrades/upgrade-image.sh --name java-api-server --tag 1.0.1`

### `rollback-image-upgrade`

Go back to the version before - in seconds while an upgrade is in progress, and by rolling out the previous version again after it was finished.

Everybody back to the old checkout lane - it never closed, so nobody has to wait. If the temporary lane is gone already, going back means opening a lane with the previous software once more and moving the customers over.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `The image list (config/images.yaml or --image-list) is read; no tool is started for that.`
  - `kubectl get deployment <name> -o go-template=<wanted and Ready pods, image>`
  - `helm status <name>-candidate --namespace=<ns>`
  - `kubectl get deployment <name>-candidate -o go-template=<wanted and Ready pods, image>`
  - `kubectl get virtualservices.networking.istio.io --all-namespaces -o go-template=<routes to the service>`
  - `kubectl patch virtualservices.networking.istio.io <route> --namespace=<its namespace> --type=json --patch-file=<destinations and weights>   (adds --dry-run=server with --dry-run)`
  - ... and 3 more (see `--help`)
- **Another example:** `./scripts/49-image-upgrades/rollback-image-upgrade.sh --name java-api-server`

### `get-image-upgrade-status`

Show where an upgrade stands - the version of each lane, ready pods, the share of requests on every route and the health of the new version.

A look at both checkout lanes: which software runs on each, are they staffed, and how many customers are sent where.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployment <name> -o go-template=<fields>`
  - `kubectl get deployment <name>-candidate -o go-template=<fields>`
- **Another example:** `./scripts/49-image-upgrades/get-image-upgrade-status.sh --name java-api-server --output json`

### `start-image-upgrade`

Start the new version of a service next to the running one (step 1 of an upgrade) - it gets no requests yet.

The store opens a second checkout lane with the new till software, right next to the old lane. No customer is sent there yet: the lane is only switched on and staffed.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `The image list (config/images.yaml or --image-list) is read; no tool is started for that.`
  - `helm status <name>-candidate --namespace=<ns>`
  - `kubectl get deployment <name> -o go-template=<chart, labels, service account, wanted pods>`
  - `helm get values <name> --namespace=<ns> -o yaml`
  - `helm upgrade --install <name>-candidate helm/java-application --namespace=<ns> --values=<values of the release <name>> --values=<settings of the new lane> --wait --timeout=<timeout>s   (adds --dry-run=server with --dry-run)`
- **Another example:** `./scripts/49-image-upgrades/start-image-upgrade.sh --name java-api-server --tag 1.0.1`

### `test-image-candidate`

Test the new version of a service before it gets any requests (step 2 of an upgrade) - pods, restarts, health endpoint and a smoke request.

A staff member takes a basket through the new lane before any customer does: does the till start, does it scan, does a receipt come out? Only a lane that passes this trial gets customers.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployment <name>-candidate -o name`
  - `kubectl get pod <from-pod> -o go-template=<fields>`
- **Another example:** `./scripts/49-image-upgrades/test-image-candidate.sh --name java-api-server --from-pod tk-mesh-test`

### `shift-image-traffic`

Move the requests to the new version step by step (step 3 of an upgrade), watch its health after every step, and go back by itself when it is unhealthy.

First one of ten customers goes to the new checkout lane, then half of them, then all. After every change the manager watches the lane for a moment. At the first sign of trouble everybody is sent back to the old lane, which never closed.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `The image list (config/images.yaml or --image-list) is read; no tool is started for that.`
  - `For every step:`
  - `kubectl get deployment <name> -o go-template=<wanted and Ready pods, image>`
  - `kubectl get deployment <name>-candidate -o go-template=<wanted and Ready pods, image>`
  - `kubectl get virtualservices.networking.istio.io --all-namespaces -o go-template=<routes to the service>`
  - `kubectl get service <name>-candidate -o name`
  - ... and 7 more (see `--help`)
- **Another example:** `./scripts/49-image-upgrades/shift-image-traffic.sh --name java-api-server`

### `set-image-traffic`

Send a share of the requests for a service to its new version and the rest to the current one - on every Istio route to the service.

The person at the entrance sends, say, one of every ten customers to the new checkout lane and the others to the old one. This script tells that person the number.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `The image list (config/images.yaml or --image-list) is read; no tool is started for that.`
  - `kubectl get deployment <name> -o go-template=<wanted and Ready pods, image>`
  - `kubectl get deployment <name>-candidate -o go-template=<wanted and Ready pods, image>`
  - `kubectl get virtualservices.networking.istio.io --all-namespaces -o go-template=<routes to the service>`
  - `kubectl get service <name>-candidate -o name`
  - `kubectl get service <name> -o go-template=<ports>   (only when the route for callers inside the mesh is written)`
  - ... and 3 more (see `--help`)
- **Another example:** `./scripts/49-image-upgrades/set-image-traffic.sh --name java-api-server --percent 10`

### `promote-image-upgrade`

Make the new version the current one (step 4 of an upgrade) - all requests go to it, the main release is upgraded, the extra lane is removed and the image list is updated.

The new checkout lane has proven itself. Now the old lane gets the new till software too, the customers go back to the main lane, and the temporary lane is closed. Last, the stock book is corrected: new version in, old version noted as the one before.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `The image list (config/images.yaml or --image-list) is read; no tool is started for that.`
  - `helm status <name>-candidate --namespace=<ns>`
  - `kubectl get deployment <name>-candidate -o go-template=<wanted and Ready pods, image>`
  - `kubectl get deployment <name> -o go-template=<wanted and Ready pods, image>`
  - `kubectl get pods --selector=app.kubernetes.io/instance=<name>-candidate -o go-template=<restarts>`
  - `Prometheus query (PROMETHEUS_URL, or the service proxy of the monitoring namespace): share of HTTP 5xx answers of <name>-candidate in the last minute (istio_requests_total); skipped with --max-error-rate off`
  - ... and 9 more (see `--help`)
- **Another example:** `./scripts/49-image-upgrades/promote-image-upgrade.sh --name java-api-server`

### `run-image-upgrade-tests`

Test the image upgrade from end to end on a TEST cluster - upgrade a service with two lanes, go back in the middle, upgrade completely and return to the first version.

A fire drill for upgrades: the store opens the extra checkout lane, moves the customers over, sends them back, does it once more for real and then returns to the old tills - on a quiet day, to be sure that everybody knows the way before it matters.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `test: list-images --kind application --image-list <work>`
  - `test: check-image-upgrade-prerequisites --name <name> --namespace <ns> --from-pod <from-pod> --image-list <work> [--skip-http-tests]`
  - `test: upgrade-image --name <name> --tag <tag> --hold --pause <pause> --drain-seconds 5 --from-pod <from-pod> --namespace <ns> --image-list <work> [--skip-http-tests]`
  - `test: test-image-candidate --name <name> --namespace <ns> --from-pod <from-pod> --image-list <work> [--skip-http-tests]`
  - `test: get-image-upgrade-status --name <name> --namespace <ns> --image-list <work>`
  - `test: rollback-image-upgrade --name <name> --drain-seconds 5 --namespace <ns> --image-list <work>`
  - ... and 3 more (see `--help`)
- **Another example:** `./scripts/42-testing/run-image-upgrade-tests.sh --namespace demo --tag 1.0.1 --yes`

## 12. Expected output

| Script | What you should see |
|---|---|
| `list-images` | The requested information on standard output. Progress and hints go to standard error. |
| `get-running-images` | The requested information on standard output. Progress and hints go to standard error. |
| `compare-images` | The requested information on standard output. Progress and hints go to standard error. |
| `set-image-version` | The requested information on standard output. Progress and hints go to standard error. |
| `check-image-upgrade-prerequisites` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `upgrade-image` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `rollback-image-upgrade` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `get-image-upgrade-status` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `start-image-upgrade` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `test-image-candidate` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `shift-image-traffic` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `set-image-traffic` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `promote-image-upgrade` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `run-image-upgrade-tests` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/49-image-upgrades/compare-images.sh` - Compare the image list with the cluster - does every service run the version the list says?
- `./scripts/49-image-upgrades/get-image-upgrade-status.sh --name java-api-server` - Show where an upgrade stands - the version of each lane, ready pods, the share of requests on every route and the health of the new version.
- `./scripts/49-image-upgrades/test-image-candidate.sh --name java-api-server` - Test the new version of a service before it gets any requests (step 2 of an upgrade) - pods, restarts, health endpoint and a smoke request.
- `./scripts/49-image-upgrades/check-image-upgrade-prerequisites.sh --name java-api-server` - Check that a service can be upgraded with two lanes - list entry, running Helm release, Istio, routes, test pod and room for high availability.
- `./scripts/49-image-upgrades/get-running-images.sh` - List every container image that pods run right now, per workload - in all namespaces, or in one.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Deploying the tag `latest`. | Nobody can say which build `latest` is, and going back to "the latest before" is impossible. Every script here refuses it. Use a fixed tag such as `1.0.1`. |
| Changing a version by hand and forgetting the list. | `compare-images` shows DIFFERENT. Either roll out what the list says with `upgrade-image`, or record what runs with `set-image-version`. |
| Sending users to a version that was never tested in the cluster. | Let `test-image-candidate` pass first. `upgrade-image` does this by itself and stops when a test fails. |
| Splitting requests for an application that keeps a session in the pod. | A user would jump between two versions. Use one step: `steps: "100"` in the list (the web applications have it). |
| Removing the new lane by hand while routes still point to it. | Requests to the lane would fail. Use `rollback-image-upgrade`: it puts the routes back first, waits, and removes the lane last. It also repairs routes that still name a lane that is gone. |
| Believing a share is moved for callers that are not in the mesh. | Only requests that pass an Istio proxy are split. A pod without a sidecar always reaches the main lane. `check-image-upgrade-prerequisites` warns about this. |
| Letting an autoscaler shrink the main lane during a long upgrade. | The fast way back then leads to too few pods - or, with KEDA and a minimum of 0, to none; the scripts refuse to send requests to a lane without a Ready pod. Hold the size with `pause-scaled-object` before a long `--hold` and run `resume-scaled-object` afterwards. |
| Upgrading while a GitOps tool heals the routes. | The scripts change the weights in the cluster. A tool that keeps VirtualServices equal to a repository (Argo CD, Flux) puts them back by itself, in the middle of the upgrade. Pause its sync for these routes first, or let that tool do the rollout. |
| Making it permanent at once and losing the fast way back. | Use `upgrade-image --hold`, watch the new version under real load, and run `promote-image-upgrade` when you are sure. |
| A new version that changes the database so that the old one breaks. | Then going back is not safe any more. Change the database in a way both versions can live with, and remove the old columns one release later. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| The new lane does not become Ready. | `get-image-upgrade-status` |
| The image cannot be pulled. | `diagnose-image-pull` |
| A test of the new version fails. | `test-image-candidate` |
| Requests fail with 503 during an upgrade. | `diagnose-503` |
| You do not know where an interrupted upgrade stands. | `get-image-upgrade-status` |
| Going back stops with exit code 15: the main lane has no Ready pod. | `scale-deployment` |
| List and cluster disagree. | `compare-images` |
| A route is not changed. | `get-virtual-services` |
| Callers inside the mesh still reach only the old version. | `check-sidecar-injection` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- The image list holds names and versions only - never a password. Registry sign-in stays where it is: in image pull secrets and in your Docker login.
- Values from the list are checked before they are used (a version, a number, a path) and are never run as shell code.
- The new lane runs under the same service account as the main lane, so Istio sees the same identity and your authorization rules apply to both lanes without change.
- Keep the list in version control. Then every version change has an author, a date and a review - and a way back.
- Every change script shows the target context and namespace first and has `--dry-run`. Going back after a finished upgrade asks before it starts.
- Requests are never sent back to a main lane without a Ready pod unless you say `--force`.
- The scripts change only plain routes and only the weights in them. They remove only what they created: the new lane and the route NAME-lanes, both marked with labels. At the end a route has its one destination again, written without a weight; a line `weight: 100` on a single destination is not written back (the meaning is the same).
- Use fixed tags, and where your registry allows it, signed or scanned images. A tag can be moved to another build by whoever may push; a digest cannot.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

An upgrade tidies up after itself: when it is finished or rolled back, no lane and no extra route is left. To undo an upgrade that is still running, or to return to the previous version afterwards:

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/49-image-upgrades/rollback-image-upgrade.sh --name java-api-server --dry-run` - Go back to the version before - in seconds while an upgrade is in progress, and by rolling out the previous version again after it was finished.

## 18. Official links

- <https://kubernetes.io/docs/tasks/run-application/configure-pdb/>
- <https://istio.io/latest/docs/ops/configuration/traffic-management/protocol-selection/>
- <https://istio.io/latest/docs/concepts/traffic-management/>
- <https://istio.io/latest/docs/reference/config/networking/virtual-service/>
- <https://istio.io/latest/docs/tasks/traffic-management/traffic-shifting/>
- <https://kubernetes.io/docs/concepts/workloads/controllers/deployment/>
- <https://helm.sh/docs/helm/helm_upgrade/>
- <https://www.shellcheck.net/wiki/Home>
- <https://bats-core.readthedocs.io/en/stable/>
- <https://pester.dev/docs/quick-start>

---

Next: [Getting Started](01-Getting-Started.md) - Back to the [list of guides](README.md).
