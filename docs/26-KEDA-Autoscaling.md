# KEDA Autoscaling

> Scale on events - a queue, a schedule, a Prometheus query - down to zero and back, and watch it happen.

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

KEDA (Kubernetes Event-driven Autoscaling) starts and stops pods based on a signal. The signal can be CPU, the length of a queue, the result of a Prometheus query, a time of day and many more.

## 2. Why it matters

The built-in autoscaler knows CPU and memory. Real load often shows elsewhere first: messages waiting in a queue, requests per second. And KEDA can scale to zero, so idle workloads cost nothing.

## 3. How it works

You describe the rule in a **ScaledObject**: which Deployment, which signal, the smallest and largest number of pods. KEDA itself switches between zero and one pod. For one to many it creates a normal HorizontalPodAutoscaler and feeds it the numbers.

That is why a workload must never have a ScaledObject **and** a separate HorizontalPodAutoscaler: two controllers would pull in different directions.

**The numbers in a rule.** `minReplicaCount` is the smallest number of pods; 0 allows scale to zero. `maxReplicaCount` is the largest. The **polling interval** says how often KEDA looks at the signal. The **cooldown period** says how long the signal must stay quiet before the last pod is stopped. The **target threshold** is the amount one pod should handle: with a target of 5 waiting messages per pod, 20 messages ask for 4 pods. The **activation threshold** is the value above which a workload at zero is woken up.

**The demonstration.** `run-keda-demo` sets up a small RabbitMQ queue, a worker that takes messages from it, and this rule: `minReplicaCount: 0`, `maxReplicaCount: 5`, `pollingInterval: 15`, `cooldownPeriod: 60`. An empty queue means no pod at all. Put messages into the queue and pods appear; about a minute after the queue is empty the last pod stops.

**Why CPU and memory cannot wake a workload from zero.** CPU and memory are measured on running pods. With zero pods there is nothing to measure, so the number can never rise. A queue is different: KEDA itself asks the queue how many messages wait, even when no pod runs. Scale to zero therefore needs a signal from outside the pods - a queue, a schedule, a Prometheus query.

**Web requests and zero pods.** A web request cannot wait in a queue by itself. Somebody has to hold the first request while a pod starts. The KEDA HTTP add-on (`install-keda-http-addon`) puts a small proxy in front of the application for this. The first caller waits for the pod to start, and all traffic must pass through that proxy. Without it, keep at least one pod for anything that answers people directly.

**Credentials.** A trigger that must sign in - to a queue or to a cloud service - gets a **TriggerAuthentication**. It points to a Kubernetes Secret or to the cloud identity of the pod. The password is never written into the ScaledObject.

**When the signal cannot be read.** A wrong address or a wrong password makes a trigger fail, and KEDA cannot decide. A **fallback** tells it how many pods to keep until the trigger works again. KEDA hands its numbers to Kubernetes as **external metrics**; `get-keda-metrics` shows them, `check-keda-scaler` and `get-keda-errors` show triggers that fail.

**When pods do not start.** KEDA only asks for pods. If the cluster has no room, new pods stay `Pending` (`diagnose-pending-pod` says why). Give workloads sensible resource requests, and always set an upper limit of pods.

## 4. Grocery store analogy

KEDA is like the supervisor who calls extra cashiers when the queue gets long and sends them home when it is quiet - even down to zero.

## 5. School analogy

KEDA is like the office that calls in extra teachers when a class is too large and sends them home when it is not needed.

## 6. Architecture diagram

**KEDA scaling**

```mermaid
flowchart TB
  SRC["Signal: CPU, queue length, Prometheus query, schedule"] --> KO["KEDA operator"]
  SO["ScaledObject: the rules"] -.-> KO
  KO -->|"0 to 1 and 1 to 0"| D["Deployment"]
  KO --> MS["KEDA metrics server"]
  MS --> HPA["HorizontalPodAutoscaler (made by KEDA)"]
  HPA -->|"1 to many"| D
  D --> P["Pods"]
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- `kubectl`, `helm`, cluster administrator rights for the installation.
- On AKS: check whether Azure already manages KEDA.
- For Prometheus triggers: Prometheus.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Look first: `detect-keda-installation`.
2. Install: `install-keda` (with `--dry-run` first), then `get-keda-status`.
3. Add rules: `install-keda-scaling` or `create-scaled-object`.
4. Check: `check-keda-scaler` and `check-scaling-target`.
5. The event-driven demonstration in one step: `run-keda-demo`. It runs `install-rabbitmq`, `deploy-queue-worker`, `create-trigger-authentication` and `create-scaled-object` for you.
6. Watch it: `watch-keda-scaling` in one terminal. In a second one `deploy-curl-test-pod`, then `generate-queue-messages`. Check with `verify-scale-up`, and about a minute after the queue is empty with `verify-scale-to-zero`.
7. Load on a web service, on purpose only: `start-load-test`, `watch-keda-scaling`, `verify-scale-up`, then `stop-load-test` and `verify-scale-down`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `KEDA_NAMESPACE` | `keda` | Namespace of KEDA. |
| `MESSAGING_NAMESPACE` | `messaging` | Namespace of the demonstration RabbitMQ. |
| `PROMETHEUS_URL` | `(empty)` | Prometheus address used by Prometheus triggers. |
| `DEMO_NAMESPACE` | `demo` | Namespace of the scaled workloads. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Find out whether KEDA is installed, by whom (Helm or the AKS add-on) and which parts run | `./scripts/32-keda/detect-keda-installation.sh` | `scripts\32-keda\detect-keda-installation.bat` |
| Install KEDA with its official Helm chart (operator, metrics API server, admission webhooks) | `./scripts/32-keda/install-keda.sh --dry-run` | `scripts\32-keda\install-keda.bat --dry-run` |
| Show a one-page health summary of KEDA - its three components, the external metrics API and the scaling rules | `./scripts/32-keda/get-keda-status.sh` | `scripts\32-keda\get-keda-status.bat` |
| Install KEDA (or reuse it) and set up two autoscaling demonstrations - an event-driven one with a RabbitMQ queue that scales from zero, and one for java-api-server | `./scripts/46-demos/run-keda-demo.sh --namespace demo --profile kind --dry-run` | `scripts\46-demos\run-keda-demo.bat --namespace demo --profile kind --dry-run` |
| Install a small RabbitMQ (one pod, management plugin, no persistent storage) for the event-driven autoscaling demonstration | `./scripts/48-optional-components/install-rabbitmq.sh --dry-run` | `scripts\48-optional-components\install-rabbitmq.bat --dry-run` |
| Deploy the demonstration worker - a tiny Deployment that takes messages from a RabbitMQ queue one by one, so a queue-driven autoscaler has something to scale | `./scripts/33-autoscaling/deploy-queue-worker.sh --namespace demo --dry-run` | `scripts\33-autoscaling\deploy-queue-worker.bat --namespace demo --dry-run` |
| Create or update a TriggerAuthentication - where a trigger finds its credentials (a Secret or a workload identity) | `./scripts/32-keda/create-trigger-authentication.sh --namespace demo --name rabbitmq-auth --secret rabbitmq-connection --parameter host=host --dry-run` | `scripts\32-keda\create-trigger-authentication.bat --namespace demo --name rabbitmq-auth --secret rabbitmq-connection --parameter host=host --dry-run` |
| Create or update a ScaledObject for a Deployment with one trigger - cpu, memory, cron, prometheus, rabbitmq, kafka or azure-servicebus | `./scripts/32-keda/create-scaled-object.sh --namespace demo --name java-api-server --type cpu --threshold 70 --min-replicas 1 --max-replicas 5 --dry-run` | `scripts\32-keda\create-scaled-object.bat --namespace demo --name java-api-server --type cpu --threshold 70 --min-replicas 1 --max-replicas 5 --dry-run` |
| Publish a number of demonstration messages to a RabbitMQ queue, to give a queue-driven autoscaler something to react to | `./scripts/33-autoscaling/generate-queue-messages.sh --namespace demo --queue orders --count 20` | `scripts\33-autoscaling\generate-queue-messages.bat --namespace demo --queue orders --count 20` |
| Take demonstration messages out of a RabbitMQ queue (and show what is left), to let a queue-driven autoscaler scale back | `./scripts/33-autoscaling/consume-queue-messages.sh --namespace demo --queue orders --count 20` | `scripts\33-autoscaling\consume-queue-messages.bat --namespace demo --queue orders --count 20` |
| Watch the autoscalers that KEDA made - current and desired replicas - refreshing until Ctrl+C or the time limit | `./scripts/32-keda/watch-keda-scaling.sh --namespace demo --interval 5 --timeout 10m` | `scripts\32-keda\watch-keda-scaling.bat --namespace demo --interval 5 --timeout 10m` |
| Verify that a Deployment scaled UP to at least a given number of ready replicas | `./scripts/33-autoscaling/verify-scale-up.sh --namespace demo --deployment java-api-server` | `scripts\33-autoscaling\verify-scale-up.bat --namespace demo --deployment java-api-server` |
| Verify that a workload reaches zero replicas once its triggers are quiet | `./scripts/33-autoscaling/verify-scale-to-zero.sh --namespace demo --deployment queue-worker` | `scripts\33-autoscaling\verify-scale-to-zero.bat --namespace demo --deployment queue-worker` |
| Install the demonstration's scaling rules (ScaledObjects for the Java applications) with the toolkit's Helm chart | `./scripts/32-keda/install-keda-scaling.sh --namespace demo --dry-run` | `scripts\32-keda\install-keda-scaling.bat --namespace demo --dry-run` |
| List ScaledObjects with target, limits, trigger types and their state (ready, active, fallback, paused) | `./scripts/32-keda/get-scaled-objects.sh --namespace demo` | `scripts\32-keda\get-scaled-objects.bat --namespace demo` |
| Show one ScaledObject in full - specification, conditions and the HPA KEDA made for it | `./scripts/32-keda/describe-scaled-object.sh --namespace demo --name java-api-server` | `scripts\32-keda\describe-scaled-object.bat --namespace demo --name java-api-server` |
| Show what the autoscaler of one ScaledObject currently measures - metric, current value and target | `./scripts/32-keda/get-keda-metrics.sh --namespace demo --name java-api-server` | `scripts\32-keda\get-keda-metrics.bat --namespace demo --name java-api-server` |
| Check one ScaledObject end to end - target, triggers, the HPA KEDA made, competing autoscalers and recent events | `./scripts/32-keda/check-keda-scaler.sh --namespace demo --name java-api-server` | `scripts\32-keda\check-keda-scaler.bat --namespace demo --name java-api-server` |
| Check that a Deployment is fit to be autoscaled - requests set, healthy, and ruled by exactly one autoscaler | `./scripts/33-autoscaling/check-scaling-target.sh --namespace demo --deployment grocery-api` | `scripts\33-autoscaling\check-scaling-target.bat --namespace demo --deployment grocery-api` |
| Start a bounded, rate-limited load test as a Kubernetes Job that ends by itself | `./scripts/33-autoscaling/start-load-test.sh --namespace demo --service java-api-server --path /api/hello --dry-run` | `scripts\33-autoscaling\start-load-test.bat --namespace demo --service java-api-server --path /api/hello --dry-run` |
| Stop a running load test at once - delete the load test Job and tell a foreground traffic generator to end | `./scripts/33-autoscaling/stop-load-test.sh --namespace demo --dry-run` | `scripts\33-autoscaling\stop-load-test.bat --namespace demo --dry-run` |

## 11. Explanation of every command

### `detect-keda-installation`

Find out whether KEDA is installed, by whom (Helm or the AKS add-on) and which parts run.

KEDA is like the supervisor who calls extra cashiers when the queue gets long and sends them home when it is quiet - even down to zero. This script works with KEDA components.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `helm list --all-namespaces --filter=keda --no-headers`
  - `kubectl get deployments --all-namespaces --selector=app in (keda-operator,keda-operator-metrics-apiserver,keda-admission-webhooks) -o go-template=<fields>`
  - `kubectl get customresourcedefinitions -o name`
  - `kubectl get scaledobjects.keda.sh --all-namespaces -o name`
  - `kubectl get apiservice v1beta1.external.metrics.k8s.io -o go-template=<fields>`
- **Another example:** `./scripts/32-keda/detect-keda-installation.sh --output json`

### `install-keda`

Install KEDA with its official Helm chart (operator, metrics API server, admission webhooks).

KEDA is the shift manager who watches the queue and calls in more cashiers. Installing it hires the manager; the rule sheets (ScaledObjects) come afterwards.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl create namespace <keda_namespace> --dry-run=client -o yaml | kubectl apply -f -`
  - `helm upgrade --install <pinned keda chart from config/versions.yaml> --wait`
- **Another example:** `./scripts/32-keda/install-keda.sh`

### `get-keda-status`

Show a one-page health summary of KEDA - its three components, the external metrics API and the scaling rules.

KEDA is like the supervisor who calls extra cashiers when the queue gets long and sends them home when it is quiet - even down to zero. This script reads the current KEDA components and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployments --all-namespaces --selector=app=keda-operator -o go-template=<fields>`
  - `kubectl get deployments --all-namespaces --selector=app=keda-operator-metrics-apiserver -o go-template=<fields>`
  - `kubectl get deployments --all-namespaces --selector=app=keda-admission-webhooks -o go-template=<fields>`
  - `kubectl get apiservice v1beta1.external.metrics.k8s.io -o go-template=<fields>`
  - `kubectl get scaledobjects.keda.sh --all-namespaces -o go-template=<fields>`
- **Another example:** `./scripts/32-keda/get-keda-status.sh --output json`

### `run-keda-demo`

Install KEDA (or reuse it) and set up two autoscaling demonstrations - an event-driven one with a RabbitMQ queue that scales from zero, and one for java-api-server.

A grocery store opens more checkouts when the queue grows and closes them when it is quiet. KEDA is the store manager who watches the queue (messages waiting, requests per second) and decides how many checkouts (pods) are open. In the queue demonstration the store even closes every checkout when nobody waits, and opens the first one when a customer arrives.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `step detect: detect-keda-installation`
  - `kubectl get customresourcedefinition scaledobjects.keda.sh -o name`
  - `step keda: install-keda`
  - `step namespace: create-namespace --namespace <ns>`
  - `kubectl get deployment rabbitmq --namespace=<messaging_namespace> -o name`
  - `step queue-secret: install-rabbitmq --app-namespace <ns>`
  - ... and 13 more (see `--help`)
- **Another example:** `./scripts/46-demos/run-keda-demo.sh --namespace demo --profile kind`

### `install-rabbitmq`

Install a small RabbitMQ (one pod, management plugin, no persistent storage) for the event-driven autoscaling demonstration.

RabbitMQ is the shop's order counter with a ticket queue: producers hand in orders (messages), workers take them one by one. KEDA counts the waiting tickets to decide how many workers are needed.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get namespace <ns> -o name`
  - `kubectl create namespace <ns> --dry-run=client -o yaml | kubectl apply -f -`
  - `kubectl get secret rabbitmq-auth -o name`
  - `kubectl create secret generic rabbitmq-auth --from-literal=username=<username> --dry-run=client -o yaml | kubectl apply -f -`
  - `kubectl patch secret rabbitmq-auth --type=merge --patch-file=<tmp>/rabbit-password.json (adds --dry-run=server with --dry-run)`
  - `kubectl apply -f <generated manifest: Deployment, Service>`
  - ... and 2 more (see `--help`)
- **Another example:** `./scripts/48-optional-components/install-rabbitmq.sh`

### `deploy-queue-worker`

Deploy the demonstration worker - a tiny Deployment that takes messages from a RabbitMQ queue one by one, so a queue-driven autoscaler has something to scale.

The worker is one cashier at the order counter. It takes one ticket from the queue, spends a moment on it, and takes the next. When many tickets wait, the shift manager (KEDA) opens more counters - more copies of this pod. When no ticket waits, all counters close.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get secret rabbitmq-connection -o name`
  - `kubectl apply -f <generated manifest: Deployment>`
- **Another example:** `./scripts/33-autoscaling/deploy-queue-worker.sh --namespace demo`

### `create-trigger-authentication`

Create or update a TriggerAuthentication - where a trigger finds its credentials (a Secret or a workload identity).

A TriggerAuthentication is a note that says 'the key for the queue is in drawer X'. The ScaledObject carries no password itself; KEDA fetches it from the Secret, or signs in with the pod's cloud identity.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get secret <secret> -o name`
  - `kubectl apply -f <generated manifest: TriggerAuthentication>`
- **Another example:** `./scripts/32-keda/create-trigger-authentication.sh --namespace demo --name servicebus-auth --pod-identity azure-workload`

### `create-scaled-object`

Create or update a ScaledObject for a Deployment with one trigger - cpu, memory, cron, prometheus, rabbitmq, kafka or azure-servicebus.

A ScaledObject is the shift manager's rule sheet: WHAT to watch (the queue at the checkout), at which number to call another cashier (the threshold), and how many cashiers there may be at least and at most.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get deployment <deployment> -o name`
  - `kubectl get horizontalpodautoscalers -o go-template=<fields>`
  - `kubectl get scaledobjects.keda.sh -o go-template=<fields>`
  - `kubectl apply -f <generated manifest: ScaledObject>`
- **Another example:** `./scripts/32-keda/create-scaled-object.sh --namespace demo --name java-api-server --type prometheus --query 'sum(rate(istio_requests_total{destination_workload="java-api-server"}[1m]))' --threshold 20 --min-replicas 1 --max-replicas 5`

### `generate-queue-messages`

Publish a number of demonstration messages to a RabbitMQ queue, to give a queue-driven autoscaler something to react to.

Each message is a customer joining the checkout queue. Put twenty in the queue and watch the shift manager (KEDA) open more checkouts; when the queue is empty again they close.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **Another example:** `./scripts/33-autoscaling/generate-queue-messages.sh --namespace demo --queue orders --count 200`

### `consume-queue-messages`

Take demonstration messages out of a RabbitMQ queue (and show what is left), to let a queue-driven autoscaler scale back.

Autoscaling is like opening more tills when the queues grow and closing them again when the store is quiet. This script takes messages off a queue.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)

### `watch-keda-scaling`

Watch the autoscalers that KEDA made - current and desired replicas - refreshing until Ctrl+C or the time limit.

KEDA is like the supervisor who calls extra cashiers when the queue gets long and sends them home when it is quiet - even down to zero. This script refreshes the view of the KEDA components every few seconds until you stop it or the time limit ends.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get horizontalpodautoscalers --selector=scaledobject.keda.sh/name -o go-template=<columns>`

### `verify-scale-up`

Verify that a Deployment scaled UP to at least a given number of ready replicas.

Autoscaling is like opening more tills when the queues grow and closing them again when the store is quiet. This script proves that the autoscaling rules really work as intended, using evidence instead of assumptions.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployment <deployment> -o name`
  - `kubectl get deployment <deployment> -o go-template=<fields>`
- **Another example:** `./scripts/33-autoscaling/verify-scale-up.sh --namespace demo --deployment java-api-server --min-replicas 3 --wait 240`

### `verify-scale-to-zero`

Verify that a workload reaches zero replicas once its triggers are quiet.

Autoscaling is like opening more tills when the queues grow and closing them again when the store is quiet. This script proves that the autoscaling rules really work as intended, using evidence instead of assumptions.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get scaledobjects.keda.sh -o go-template=<fields>`
- **Another example:** `./scripts/33-autoscaling/verify-scale-to-zero.sh --namespace demo --deployment queue-worker --wait 600`

### `install-keda-scaling`

Install the demonstration's scaling rules (ScaledObjects for the Java applications) with the toolkit's Helm chart.

KEDA is like the supervisor who calls extra cashiers when the queue gets long and sends them home when it is quiet - even down to zero. This script installs the pinned version of the KEDA components with Helm and waits until it is ready.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get customresourcedefinition scaledobjects.keda.sh -o name`
  - `helm upgrade --install <release> <root>/helm/keda-scaling --namespace <ns> [--version ] --wait`
- **Another example:** `./scripts/32-keda/install-keda-scaling.sh --namespace demo --profile kind`

### `get-scaled-objects`

List ScaledObjects with target, limits, trigger types and their state (ready, active, fallback, paused).

KEDA is like the supervisor who calls extra cashiers when the queue gets long and sends them home when it is quiet - even down to zero. This script reads the current KEDA components and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get scaledobjects.keda.sh [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/32-keda/get-scaled-objects.sh --all-namespaces --output json`

### `describe-scaled-object`

Show one ScaledObject in full - specification, conditions and the HPA KEDA made for it.

KEDA is like the supervisor who calls extra cashiers when the queue gets long and sends them home when it is quiet - even down to zero. This script prints the full details of one KEDA component, including recent events, so you can read its whole story.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get scaledobjects.keda.sh <name> -o yaml`
  - `kubectl get horizontalpodautoscalers --selector=scaledobject.keda.sh/name=<name> --ignore-not-found`

### `get-keda-metrics`

Show what the autoscaler of one ScaledObject currently measures - metric, current value and target.

KEDA is like the supervisor who calls extra cashiers when the queue gets long and sends them home when it is quiet - even down to zero. This script reads the current KEDA components and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get apiservice v1beta1.external.metrics.k8s.io -o go-template=<fields>`
  - `kubectl get scaledobjects.keda.sh <name> -o go-template=<fields>`
  - `kubectl get horizontalpodautoscalers --selector=scaledobject.keda.sh/name=<name> -o go-template=<fields>`

### `check-keda-scaler`

Check one ScaledObject end to end - target, triggers, the HPA KEDA made, competing autoscalers and recent events.

KEDA is like the supervisor who calls extra cashiers when the queue gets long and sends them home when it is quiet - even down to zero. This script inspects the KEDA components and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get scaledobjects.keda.sh <name> -o go-template=<fields>`
  - `kubectl get scaledobjects.keda.sh <name> -o name`
  - `kubectl get deployment <target> -o name`
  - `kubectl get horizontalpodautoscalers --selector=scaledobject.keda.sh/name=<name> -o name`
  - `kubectl get horizontalpodautoscalers -o go-template=<fields>`
  - `kubectl get pods --selector=app.kubernetes.io/name=<target> -o go-template=<fields>`
  - ... and 1 more (see `--help`)
- **Another example:** `./scripts/32-keda/check-keda-scaler.sh --namespace demo --name queue-worker --output json`

### `check-scaling-target`

Check that a Deployment is fit to be autoscaled - requests set, healthy, and ruled by exactly one autoscaler.

Autoscaling is like opening more tills when the queues grow and closing them again when the store is quiet. This script inspects the autoscaling rules and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployment <deployment> -o name`
  - `kubectl get deployment <deployment> -o go-template=<fields>`
  - `kubectl get horizontalpodautoscalers -o go-template=<fields>`
  - `kubectl get customresourcedefinition scaledobjects.keda.sh -o name`
  - `kubectl get scaledobjects.keda.sh -o go-template=<fields>`
  - `kubectl get horizontalpodautoscalers,scaledobjects.keda.sh -o go-template=<fields>`
  - ... and 1 more (see `--help`)
- **Another example:** `./scripts/33-autoscaling/check-scaling-target.sh --namespace demo --deployment java-api-server --output json`

### `start-load-test`

Start a bounded, rate-limited load test as a Kubernetes Job that ends by itself.

Autoscaling is like opening more tills when the queues grow and closing them again when the store is quiet. This script starts a controlled, limited activity.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get service <service> -o go-template=<fields>`
  - `kubectl get job <name> -o name`
  - `kubectl apply -f <generated manifest: Job>`
- **Another example:** `./scripts/33-autoscaling/start-load-test.sh --namespace demo --service java-api-server --path /api/hello --rate 20 --duration 180 --concurrency 2 --yes`

### `stop-load-test`

Stop a running load test at once - delete the load test Job and tell a foreground traffic generator to end.

Autoscaling is like opening more tills when the queues grow and closing them again when the store is quiet. This script stops an activity that this toolkit started.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get job <name> -o go-template=<fields>`
  - `kubectl get job <name> -o name`
  - `kubectl delete job <name> --cascade=foreground --wait=false (adds --dry-run=server with --dry-run)`
  - `kubectl get pod <from-pod> -o name`
  - `kubectl exec <from-pod> -- touch /tmp/tk-stop-traffic`
- **Another example:** `./scripts/33-autoscaling/stop-load-test.sh --namespace demo`

## 12. Expected output

| Script | What you should see |
|---|---|
| `detect-keda-installation` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `install-keda` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `get-keda-status` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `run-keda-demo` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `install-rabbitmq` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `deploy-queue-worker` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `create-trigger-authentication` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `create-scaled-object` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `generate-queue-messages` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `consume-queue-messages` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `watch-keda-scaling` | A table with one row per item. Columns: NAMESPACE, HPA, TARGET, CURRENT, DESIRED, MIN, MAX, LAST-SCALE. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `verify-scale-up` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `verify-scale-to-zero` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `install-keda-scaling` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `get-scaled-objects` | A table with one row per item. Columns: NAMESPACE, NAME, TARGET, MIN, MAX, TRIGGERS, READY, ACTIVE, FALLBACK, PAUSED. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `describe-scaled-object` | The requested information on standard output. Progress and hints go to standard error. |
| `get-keda-metrics` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-keda-scaler` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-scaling-target` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `start-load-test` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `stop-load-test` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/32-keda/get-keda-status.sh` - Show a one-page health summary of KEDA - its three components, the external metrics API and the scaling rules.
- `./scripts/32-keda/check-keda-scaler.sh --namespace demo --name java-api-server` - Check one ScaledObject end to end - target, triggers, the HPA KEDA made, competing autoscalers and recent events.
- `./scripts/33-autoscaling/check-scaling-target.sh --namespace demo --deployment grocery-api` - Check that a Deployment is fit to be autoscaled - requests set, healthy, and ruled by exactly one autoscaler.
- `./scripts/34-prometheus/check-keda-metrics.sh` - Check that KEDA's own metrics arrive in Prometheus and show scaler activity and errors.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| A ScaledObject and a separate HPA on the same Deployment. | They fight. `check-scaling-target` finds it; the create scripts refuse it. |
| Scaling to zero something that must answer at once. | The first request waits for a pod to start. Keep at least one pod, or use the HTTP add-on. |
| Limits so tight that scaling flaps. | Set a cooldown and a sensible target value; watch with `watch-keda-scaling`. |
| Leaving a load test running. | Load tests are time-limited and rate-limited, and `stop-load-test` ends them. `cleanup-load-tests` removes leftovers. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| The ScaledObject is not Ready. | `diagnose-keda` |
| Nothing scales. | `diagnose-hpa` |
| A trigger cannot read its source. | `get-keda-errors` |
| Pods cannot be scheduled. | `diagnose-pending-pod` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Load tests are off by default, started only on purpose, limited in rate and time, and aimed only at the demonstration services.
- Trigger credentials go into a TriggerAuthentication that points to a Secret - never into the ScaledObject.
- Set an upper limit of pods, so that a fault cannot scale without bound.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/33-autoscaling/stop-load-test.sh --namespace demo --dry-run` - Stop a running load test at once - delete the load test Job and tell a foreground traffic generator to end.
- `./scripts/45-cleanup/cleanup-load-tests.sh --namespace demo --dry-run` - Delete every load test Job that start-load-test created in a namespace.
- `./scripts/32-keda/delete-scaled-object.sh --namespace demo --name java-api-server --dry-run` - Delete a ScaledObject. KEDA removes its HPA; the workload keeps the replica count it has at that moment.
- `./scripts/48-optional-components/uninstall-rabbitmq.sh --dry-run` - Remove the demonstration RabbitMQ and its Secrets (all queued messages are lost).
- `./scripts/32-keda/uninstall-keda-scaling.sh --namespace demo --dry-run` - Remove the demonstration's scaling rules (the workloads keep their current replica count).
- `./scripts/32-keda/uninstall-keda.sh --dry-run` - Remove KEDA. ScaledObjects stop working and their HPAs disappear; workloads keep their current replica count.

## 18. Official links

- <https://keda.sh/docs/latest/concepts/>
- <https://keda.sh/docs/latest/concepts/scaling-deployments/>
- <https://keda.sh/docs/latest/reference/scaledobject-spec/>
- <https://keda.sh/docs/latest/scalers/>
- <https://learn.microsoft.com/azure/aks/keda-about>
- <https://kubernetes.io/docs/concepts/overview/>
- <https://istio.io/latest/docs/setup/getting-started/>
- <https://www.keycloak.org/getting-started/getting-started-kube>
- <https://www.rabbitmq.com/docs>
- <https://external-secrets.io/latest/>

---

Next: [Prometheus Queries](27-Prometheus-Queries.md) - Back to the [list of guides](README.md).
