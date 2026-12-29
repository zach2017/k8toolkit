# Hands-On Labs

> Twenty-three exercises, from looking at a cluster to the complete security demonstration and an upgrade without downtime - each with a goal, steps and a question.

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

A lab is a guided exercise. You run a few commands, look at the result, and answer one question that shows whether the idea has landed. Each lab is one folder in `examples/`.

## 2. Why it matters

Reading is quick to forget. Doing it yourself - and breaking it, and fixing it - is how the ideas stick.

## 3. How it works

Every lab has the same five steps: check what you need, set up, verify, test, clean up. A step is a short list of toolkit scripts, so nothing in a lab is magic: you can run each line by itself and read its help.

The labs build on each other. Labs 01 to 04 need only a cluster; 05 to 07 add Istio; 08 to 10 add the database and Keycloak; 11 to 15 add the applications and their security; 16 and 17 add scaling and monitoring; 18 to 21 stand alone; 22 does everything; 23 upgrades one of the applications to a new image version and brings it back.

## 4. Grocery store analogy

A demonstration is like a guided tour of the store for new employees: the same steps, in order, with someone explaining.

## 5. School analogy

A demonstration is like a guided tour of the school for new students: the same steps, in order, with someone explaining.

## 6. Architecture diagram

**Complete platform architecture**

```mermaid
flowchart TB
  B["Browser"] -->|"HTTPS"| GW["Istio ingress gateway"]
  GW --> HOME["java-home (public)"]
  GW --> WEB["java-web-client (login)"]
  GW --> ADMIN["java-admin (admin role)"]
  GW --> API["java-api-server (tokens)"]
  GW --> KC["Keycloak"]
  WEB -->|"Bearer token"| API
  ADMIN -->|"Bearer token"| API
  SVC["java-service-client"] -->|"client credentials token"| API
  WEB -. "sign-in" .-> KC
  ADMIN -. "sign-in" .-> KC
  SVC -. "token" .-> KC
  API -. "signing keys" .-> KC
  KC --> PG[("PostgreSQL")]
  MC["java-mtls-client"] ==>|"mutual TLS"| MS["java-mtls-server"]
  KEDA["KEDA"] -. "scales" .-> API
  PROM["Prometheus"] -. "scrapes" .-> API
  PROM --> GRAF["Grafana"]
  ISTIOD["istiod"] -. "certificates and rules" .-> GW
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- A **test** cluster: Kind or Docker Desktop is ideal.
- `kubectl`, `helm`, Docker; for some labs `openssl` or the Azure CLI.
- About 8 GB of free memory for the later labs.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Create your profile: `initialize-config`.
2. Open the folder of lab 01 in `examples/` and run its five steps in order.
3. Add `--dry-run` to a setup step to see what it would do first.
4. After each lab, answer its question below before you clean up.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

This topic has no settings of its own. The general settings (profile, context, namespace, timeout, output format) are explained in [04-Configuration-Profiles.md](04-Configuration-Profiles.md).

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Run the smallest demonstration - check the cluster, create the namespace and deploy the public home page | `./scripts/46-demos/run-basic-demo.sh --namespace demo --profile kind --dry-run` | `scripts\46-demos\run-basic-demo.bat --namespace demo --profile kind --dry-run` |
| Install the service mesh with a gateway and an HTTPS route to the home page (or reuse an existing Istio) | `./scripts/46-demos/run-istio-demo.sh --namespace demo --profile kind --dry-run` | `scripts\46-demos\run-istio-demo.bat --namespace demo --profile kind --dry-run` |
| Install PostgreSQL and Keycloak and configure the demonstration realm with its roles, groups, clients and users (or reuse what is there) | `./scripts/46-demos/run-keycloak-demo.sh --namespace demo --profile kind --dry-run` | `scripts\46-demos\run-keycloak-demo.bat --namespace demo --profile kind --dry-run` |
| Build and deploy the Java applications with single sign-on and test the sign-in (needs Keycloak; run-keycloak-demo provides it) | `./scripts/46-demos/run-sso-demo.sh --namespace demo --profile kind --dry-run` | `scripts\46-demos\run-sso-demo.bat --namespace demo --profile kind --dry-run` |
| Switch on mutual TLS in the mesh step by step and deploy the two Java applications that do mutual TLS themselves | `./scripts/46-demos/run-mtls-demo.sh --namespace demo --profile kind --dry-run` | `scripts\46-demos\run-mtls-demo.bat --namespace demo --profile kind --dry-run` |
| Install KEDA (or reuse it) and set up two autoscaling demonstrations - an event-driven one with a RabbitMQ queue that scales from zero, and one for java-api-server | `./scripts/46-demos/run-keda-demo.sh --namespace demo --profile kind --dry-run` | `scripts\46-demos\run-keda-demo.bat --namespace demo --profile kind --dry-run` |
| Install Prometheus and Grafana with the demonstration dashboards and alerts (or reuse an existing Prometheus) | `./scripts/46-demos/run-monitoring-demo.sh --profile kind --dry-run` | `scripts\46-demos\run-monitoring-demo.bat --profile kind --dry-run` |
| Run the complete demonstration in 36 steps - cluster checks, PostgreSQL, Istio, Keycloak, the Java applications, security, and optionally mutual TLS, KEDA and monitoring | `./scripts/46-demos/run-complete-demo.sh --profile kind --namespace demo --dry-run` | `scripts\46-demos\run-complete-demo.bat --profile kind --namespace demo --dry-run` |
| Check the complete demonstration again without changing anything - applications, sign-in, roles, mesh security and scaling | `./scripts/46-demos/verify-complete-demo.sh --namespace demo` | `scripts\46-demos\verify-complete-demo.bat --namespace demo` |
| Remove what the complete demonstration installed - by default only in the demonstration namespace | `./scripts/46-demos/cleanup-complete-demo.sh --namespace demo --dry-run` | `scripts\46-demos\cleanup-complete-demo.bat --namespace demo --dry-run` |

### The labs

Each lab is one folder in `examples/`. Do them in order; every lab says what it needs from earlier ones.

#### Lab 01: Cluster health

**Goal:** How to look at a cluster before you touch it: who you are connected to, whether the control plane answers, what is failing right now.

**Picture it:** Before the store opens, the manager walks through it: are the lights on, do the tills work, is a freezer beeping? Nothing is moved - the manager only looks.

**Folder:** [`examples/01-cluster-health`](../examples/01-cluster-health/README.md)

**Do this:**

1. Check what the example needs: `./01-check-prerequisites.sh --profile kind --namespace demo`
2. Set up: `./02-setup.sh --profile kind --namespace demo`
3. Verify: `./03-verify.sh --profile kind --namespace demo`
4. Test: `./04-test.sh --profile kind --namespace demo`
5. Clean up: `./05-cleanup.sh --profile kind --namespace demo`

**You should see:** Every step prints a report. Nothing in the cluster is created or changed; "cleanup" only shows that the example left nothing behind.

**Check yourself:** Which context were you connected to, and how did you find out without changing anything?

**If it fails:** `diagnose-cluster`, `check-cluster-connectivity`, `check-cluster-permissions`

#### Lab 02: A first Deployment and Service

**Goal:** How a Deployment keeps pods running, how a Service gives them one stable address, and how scaling and restarting work.

**Picture it:** You open a new till: the store manager (Deployment) makes sure the right number of cashiers (pods) are at work, and the sign "Tills" (Service) points customers to whichever cashier is free.

**Folder:** [`examples/02-simple-deployment`](../examples/02-simple-deployment/README.md)

**Do this:**

1. Check what the example needs: `./01-check-prerequisites.sh --profile kind --namespace demo`
2. Set up: `./02-setup.sh --profile kind --namespace demo`
3. Verify: `./03-verify.sh --profile kind --namespace demo`
4. Test: `./04-test.sh --profile kind --namespace demo`
5. Clean up: `./05-cleanup.sh --profile kind --namespace demo --yes`

**You should see:** A Deployment "hello-web" with ready pods and a Service of the same name. The test scales it to two pods and restarts it without downtime.

**Check yourself:** You deleted one pod by hand. Why is there a new one a few seconds later, and who started it?

**If it fails:** `diagnose-deployment`, `diagnose-pod`, `diagnose-image-pull`

#### Lab 03: Services, DNS and network policies

**Goal:** How pods find each other by name, how to test a connection from inside the cluster, and how a network policy closes doors.

**Picture it:** Departments call each other by their internal extension, not by the name of the person on shift. A locked staff door (network policy) only opens for the departments on its list.

**Folder:** [`examples/03-service-networking`](../examples/03-service-networking/README.md)

**Do this:**

1. Check what the example needs: `./01-check-prerequisites.sh --profile kind --namespace demo`
2. Set up: `./02-setup.sh --profile kind --namespace demo`
3. Verify: `./03-verify.sh --profile kind --namespace demo`
4. Test: `./04-test.sh --profile kind --namespace demo`
5. Clean up: `./05-cleanup.sh --profile kind --namespace demo --yes`

**You should see:** The test pod resolves "hello-web" and gets an answer from it. The network policy is listed and selects existing pods.

**Check yourself:** Why do callers use the Service name and not the address of a pod?

**If it fails:** `diagnose-dns`, `diagnose-service`, `diagnose-network`

#### Lab 04: A Java 25 Spring Boot application with Helm

**Goal:** How the toolkit builds a container image, installs it with the Helm chart, and checks health, readiness and logs.

**Picture it:** A new department arrives as a ready-made kit (the chart): shelves, signs and opening hours are all in the box. You only say which goods (the image) go on the shelves.

**Folder:** [`examples/04-java-application`](../examples/04-java-application/README.md)

**Do this:**

1. Check what the example needs: `./01-check-prerequisites.sh --profile kind --namespace demo`
2. Set up: `./02-setup.sh --profile kind --namespace demo`
3. Verify: `./03-verify.sh --profile kind --namespace demo`
4. Test: `./04-test.sh --profile kind --namespace demo`
5. Clean up: `./05-cleanup.sh --profile kind --namespace demo --yes`

**You should see:** The Helm release "java-home" is deployed, its pod is ready, health is UP and the log shows no errors.

**Check yourself:** The pod is Running but not Ready. Which two scripts show you why?

**If it fails:** `diagnose-java-startup`, `diagnose-helm`, `diagnose-image-pull`

#### Lab 05: Install Istio

**Goal:** How to install the service mesh in three parts - base, control plane, ingress gateway - and how to check each part.

**Picture it:** The store hires a security and logistics team (Istio): a head office (istiod), a guard for every department (sidecars) and one staffed front entrance (the gateway).

**Folder:** [`examples/05-istio-installation`](../examples/05-istio-installation/README.md)

**Do this:**

1. Check what the example needs: `./01-check-prerequisites.sh --profile kind --namespace demo`
2. Set up: `./02-setup.sh --profile kind --namespace demo`
3. Verify: `./03-verify.sh --profile kind --namespace demo`
4. Test: `./04-test.sh --profile kind --namespace demo`
5. Clean up: `./05-cleanup.sh --profile kind --namespace demo --yes`

**You should see:** Three Helm releases (istio-base, istiod, istio-ingressgateway) are deployed and their pods are ready.

**Check yourself:** Why are there three installation steps, and what would break if you skipped the first?

**If it fails:** `diagnose-istio`, `diagnose-istio-gateway`, `get-istio-errors`

#### Lab 06: Route traffic through the Istio gateway

**Goal:** How a request from outside reaches the right application: Gateway, host names, paths and routes.

**Picture it:** At the entrance a greeter reads your shopping list and sends you to the right aisle: bread to the bakery, "/api" to the service desk.

**Folder:** [`examples/06-istio-routing`](../examples/06-istio-routing/README.md)

**Do this:**

1. Check what the example needs: `./01-check-prerequisites.sh --profile kind --namespace demo`
2. Set up: `./02-setup.sh --profile kind --namespace demo`
3. Verify: `./03-verify.sh --profile kind --namespace demo`
4. Test: `./04-test.sh --profile kind --namespace demo`
5. Clean up: `./05-cleanup.sh --profile kind --namespace demo --yes`

**You should see:** One Gateway and the VirtualServices of the demonstration exist; every route points at an existing Service, and no two routes claim the same host and path.

**Check yourself:** Two routes claim the same host and path. Which script finds that, and why is it a problem?

**If it fails:** `diagnose-ingress-gateway`, `diagnose-404`, `diagnose-503`

#### Lab 07: Mutual TLS in the mesh

**Goal:** How sidecars prove who they are to each other, how to switch from PERMISSIVE to STRICT safely, and how to prove that plain text is refused.

**Picture it:** Staff show their badge to each other at every stockroom door - both sides. A visitor without a badge does not get in, however polite.

**Folder:** [`examples/07-istio-mtls`](../examples/07-istio-mtls/README.md)

**Do this:**

1. Check what the example needs: `./01-check-prerequisites.sh --profile kind --namespace demo`
2. Set up: `./02-setup.sh --profile kind --namespace demo`
3. Verify: `./03-verify.sh --profile kind --namespace demo`
4. Test: `./04-test.sh --profile kind --namespace demo`
5. Clean up: `./05-cleanup.sh --profile kind --namespace demo --yes`

**You should see:** A call from a pod with a sidecar succeeds; the same call from a pod outside the mesh is refused. An HTTP 200 alone would prove nothing - the pair of results does.

**Check yourself:** Why does one successful request not prove that mutual TLS is on?

**If it fails:** `diagnose-mtls`, `diagnose-sidecar`, `get-proxy-certificates`

#### Lab 08: PostgreSQL for Keycloak

**Goal:** How to install a database whose password you never type on a command line, how to check it, and how to back it up.

**Picture it:** The store gets a safe for its ledgers. The combination is set once, kept in a sealed envelope (a Secret), and nobody shouts it across the shop.

**Folder:** [`examples/08-postgresql`](../examples/08-postgresql/README.md)

**Do this:**

1. Check what the example needs: `./01-check-prerequisites.sh --profile kind --namespace demo`
2. Set up: `./02-setup.sh --profile kind --namespace demo`
3. Verify: `./03-verify.sh --profile kind --namespace demo`
4. Test: `./04-test.sh --profile kind --namespace demo`
5. Clean up: `./05-cleanup.sh --profile kind --namespace demo --yes`

**You should see:** A StatefulSet "postgresql" with a bound volume; the database answers and lists the keycloak database.

**Check yourself:** Where is the database password stored, and why was it never typed on a command line?

**If it fails:** `diagnose-postgresql`, `diagnose-pvc`, `get-postgresql-errors`

#### Lab 09: Install Keycloak

**Goal:** How to install the identity provider on top of PostgreSQL and check its health, host name and discovery document.

**Picture it:** The customer service desk where membership cards are issued: one desk for the whole store, so no department keeps its own list of customers.

**Folder:** [`examples/09-keycloak`](../examples/09-keycloak/README.md)

**Do this:**

1. Check what the example needs: `./01-check-prerequisites.sh --profile kind --namespace demo`
2. Set up: `./02-setup.sh --profile kind --namespace demo`
3. Verify: `./03-verify.sh --profile kind --namespace demo`
4. Test: `./04-test.sh --profile kind --namespace demo`
5. Clean up: `./05-cleanup.sh --profile kind --namespace demo --yes`

**You should see:** Keycloak is ready, connected to PostgreSQL, and answers on its internal address. The administrator password exists only in a Secret.

**Check yourself:** What is the difference between the internal address of Keycloak and the issuer in a token?

**If it fails:** `diagnose-keycloak`, `get-keycloak-errors`, `check-keycloak-https`

#### Lab 10: The demonstration realm

**Goal:** How realm, roles, groups, clients and users are created from a chart - repeatable, without resetting passwords or client secrets on every run.

**Picture it:** The membership rule book: which cards exist (roles), which clubs (groups), which tills accept cards (clients) - written down once and applied the same way every time.

**Folder:** [`examples/10-keycloak-realm`](../examples/10-keycloak-realm/README.md)

**Do this:**

1. Check what the example needs: `./01-check-prerequisites.sh --profile kind --namespace demo`
2. Set up: `./02-setup.sh --profile kind --namespace demo`
3. Verify: `./03-verify.sh --profile kind --namespace demo`
4. Test: `./04-test.sh --profile kind --namespace demo`
5. Clean up: `./05-cleanup.sh --profile kind --namespace demo --yes`

**You should see:** Realm "demorealm" with the roles admin, developer, user, viewer, service-reader and service-writer, four groups, four clients and four demonstration users.

**Check yourself:** You run the realm installation a second time. Why do the user passwords and client secrets stay the same?

**If it fails:** `diagnose-keycloak`, `get-keycloak-events`, `diagnose-oidc`

#### Lab 11: A Java API that checks tokens

**Goal:** How a Spring Boot resource server validates a JWT - signature, issuer, audience, expiry - and answers 401 or 403 instead of redirecting.

**Picture it:** The pharmacy counter checks every prescription: is it signed by a real doctor (signature), written for this pharmacy (audience), and still valid (expiry)?

**Folder:** [`examples/11-java-oidc`](../examples/11-java-oidc/README.md)

**Do this:**

1. Check what the example needs: `./01-check-prerequisites.sh --profile kind --namespace demo`
2. Set up: `./02-setup.sh --profile kind --namespace demo`
3. Verify: `./03-verify.sh --profile kind --namespace demo`
4. Test: `./04-test.sh --profile kind --namespace demo`
5. Clean up: `./05-cleanup.sh --profile kind --namespace demo --yes`

**You should see:** /api/hello answers without a token; /api/profile answers 401 without one, and 401 again for a forged, an expired and a wrong-audience token.

**Check yourself:** The API answers 401 for a token with the wrong audience. What does "audience" protect against?

**If it fails:** `diagnose-jwt`, `diagnose-401`, `diagnose-oidc`

#### Lab 12: Single sign-on for the browser applications

**Goal:** The whole browser journey: public home page, redirect to Keycloak, sign-in with PKCE, a second application without a second password, logout everywhere.

**Picture it:** You show your membership card once at the entrance desk and get a wristband. Every department accepts the wristband; when you leave, it is cut off - for all departments at once.

**Folder:** [`examples/12-single-sign-on`](../examples/12-single-sign-on/README.md)

**Do this:**

1. Check what the example needs: `./01-check-prerequisites.sh --profile kind --namespace demo`
2. Set up: `./02-setup.sh --profile kind --namespace demo`
3. Verify: `./03-verify.sh --profile kind --namespace demo`
4. Test: `./04-test.sh --profile kind --namespace demo`
5. Clean up: `./05-cleanup.sh --profile kind --namespace demo --yes`

**You should see:** The home page is public; a protected page sends a browser to Keycloak; one sign-in opens both applications; logout ends the session in Keycloak and in both applications.

**Check yourself:** Why does the second application not ask for the password again?

**If it fails:** `diagnose-sso`, `diagnose-oidc`, `check-oidc-redirect`

#### Lab 13: Roles decide what you may do

**Goal:** How roles from Keycloak become permissions in the API, and how to prove the whole role table - not just one happy case.

**Picture it:** Every employee has a badge, but only pharmacists open the medicine cabinet and only managers open the safe. The till tests every badge against every door.

**Folder:** [`examples/13-role-based-access`](../examples/13-role-based-access/README.md)

**Do this:**

1. Check what the example needs: `./01-check-prerequisites.sh --profile kind --namespace demo`
2. Set up: `./02-setup.sh --profile kind --namespace demo`
3. Verify: `./03-verify.sh --profile kind --namespace demo`
4. Test: `./04-test.sh --profile kind --namespace demo`
5. Clean up: `./05-cleanup.sh --profile kind --namespace demo --yes`

**You should see:** viewer may read products but not inventory; user may read both; developer may also create and update; only admin may delete and read the admin status.

**Check yourself:** Which role may delete a product, and where in the code is that written down?

**If it fails:** `diagnose-403`, `diagnose-jwt`, `describe-keycloak-client`

#### Lab 14: A program signs in (Client Credentials)

**Goal:** How a service without a user gets its own token from Keycloak, calls the API with it, and is limited to exactly what its service roles allow.

**Picture it:** The delivery driver has no customer card. The driver has a supplier pass: it opens the loading bay and nothing else.

**Folder:** [`examples/14-service-to-service`](../examples/14-service-to-service/README.md)

**Do this:**

1. Check what the example needs: `./01-check-prerequisites.sh --profile kind --namespace demo`
2. Set up: `./02-setup.sh --profile kind --namespace demo`
3. Verify: `./03-verify.sh --profile kind --namespace demo`
4. Test: `./04-test.sh --profile kind --namespace demo`
5. Clean up: `./05-cleanup.sh --profile kind --namespace demo --yes`

**You should see:** The service gets a token with the role service-reader, reads products through the API, and is refused (403) when it tries to write.

**Check yourself:** The service has no user. Whose roles are in its token?

**If it fails:** `diagnose-jwt`, `diagnose-403`, `diagnose-oidc`

#### Lab 15: Mutual TLS between two Java applications

**Goal:** How two Spring Boot applications prove their identity to each other with their own certificates - and how wrong certificates are refused.

**Picture it:** Two branch managers exchange the cash box. Each checks the other's company ID against the head-office list before letting go of the box.

**Folder:** [`examples/15-java-mtls`](../examples/15-java-mtls/README.md)

**Do this:**

1. Check what the example needs: `./01-check-prerequisites.sh --profile kind --namespace demo`
2. Set up: `./02-setup.sh --profile kind --namespace demo`
3. Verify: `./03-verify.sh --profile kind --namespace demo`
4. Test: `./04-test.sh --profile kind --namespace demo`
5. Clean up: `./05-cleanup.sh --profile kind --namespace demo --yes`

**You should see:** The trusted client is accepted and named by the server; a call without a client certificate, with an untrusted server and with a wrong host name each fail in the expected way.

**Check yourself:** What is the difference between mutual TLS from the mesh and mutual TLS in the Java application itself?

**If it fails:** `diagnose-mtls`, `diagnose-certificate`, `validate-certificate-chain`

#### Lab 16: Event-driven autoscaling with KEDA

**Goal:** How KEDA scales a Deployment from a signal (CPU, a queue, a Prometheus query), down to zero and back, and how to watch it happen.

**Picture it:** When the queue at the tills grows, the manager opens more tills; when the store is empty, all but one close. KEDA is the manager watching the queue.

**Folder:** [`examples/16-keda-autoscaling`](../examples/16-keda-autoscaling/README.md)

**Do this:**

1. Check what the example needs: `./01-check-prerequisites.sh --profile kind --namespace demo`
2. Set up: `./02-setup.sh --profile kind --namespace demo`
3. Verify: `./03-verify.sh --profile kind --namespace demo`
4. Test: `./04-test.sh --profile kind --namespace demo`
5. Clean up: `./05-cleanup.sh --profile kind --namespace demo --yes`

**You should see:** KEDA is installed, a small RabbitMQ and the demonstration worker run, and the ScaledObject queue-worker is Ready with 0 to 5 pods. With an empty queue the worker has no pod at all. Messages are never sent by the example: put them into the queue yourself with generate-queue-messages and watch with watch-keda-scaling.

**Check yourself:** Why must a Deployment never have a ScaledObject and a separate HorizontalPodAutoscaler at the same time?

**If it fails:** `diagnose-keda`, `diagnose-hpa`, `get-keda-errors`

#### Lab 17: Monitoring with Prometheus and Grafana

**Goal:** How metrics are collected from the applications, how to ask Prometheus a question, and how dashboards are loaded.

**Picture it:** The store counts customers at the door, items per till and the temperature of every freezer - and draws them on a board in the office.

**Folder:** [`examples/17-prometheus-monitoring`](../examples/17-prometheus-monitoring/README.md)

**Do this:**

1. Check what the example needs: `./01-check-prerequisites.sh --profile kind --namespace demo`
2. Set up: `./02-setup.sh --profile kind --namespace demo`
3. Verify: `./03-verify.sh --profile kind --namespace demo`
4. Test: `./04-test.sh --profile kind --namespace demo`
5. Clean up: `./05-cleanup.sh --profile kind --namespace demo --yes`

**You should see:** Prometheus scrapes the applications, the query "up" returns their targets, and the toolkit's dashboards are listed in Grafana.

**Check yourself:** A query returns nothing. Why is that not proof that everything is healthy?

**If it fails:** `diagnose-prometheus`, `check-prometheus-scraping`, `get-prometheus-targets`

#### Lab 18: Find out what is wrong

**Goal:** How to go from "it does not work" to a cause: the error catalog, the diagnose scripts, and a support bundle without secrets.

**Picture it:** A freezer is warm. You do not replace the store: you check the plug, the door, the thermostat - in that order - and write down what you saw.

**Folder:** [`examples/18-troubleshooting`](../examples/18-troubleshooting/README.md)

**Do this:**

1. Check what the example needs: `./01-check-prerequisites.sh --profile kind --namespace demo`
2. Set up: `./02-setup.sh --profile kind --namespace demo`
3. Verify: `./03-verify.sh --profile kind --namespace demo`
4. Test: `./04-test.sh --profile kind --namespace demo`
5. Clean up: `./05-cleanup.sh --profile kind --namespace demo`

**You should see:** Each diagnosis lists what it confirmed, what are only possible causes, and which script to run next. The support bundle contains no Secret values.

**Check yourself:** What is the difference between a confirmed error and a possible cause?

**If it fails:** `diagnose-pod`, `diagnose-deployment`, `diagnose-service`

#### Lab 19: Backup and restore

**Goal:** How to save the configuration of a namespace without its secrets, check the backup, and restore from it.

**Picture it:** Every evening the day's ledgers are copied and the copy leaves the building. The keys to the safe are NOT in that copy.

**Folder:** [`examples/19-backup-restore`](../examples/19-backup-restore/README.md)

**Do this:**

1. Check what the example needs: `./01-check-prerequisites.sh --profile kind --namespace demo`
2. Set up: `./02-setup.sh --profile kind --namespace demo`
3. Verify: `./03-verify.sh --profile kind --namespace demo`
4. Test: `./04-test.sh --profile kind --namespace demo`
5. Clean up: `./05-cleanup.sh --profile kind --namespace demo`

**You should see:** A backup folder with manifests and checksums, without Secret values. The restore is only previewed here (--dry-run); the README shows the real restore.

**Check yourself:** Why are Secret values left out of a backup unless you ask for them?

**If it fails:** `validate-backup`, `diagnose-namespace`, `verify-restore`

#### Lab 20: The same platform on Azure AKS

**Goal:** How to sign in, get credentials, check what AKS already manages (Istio, KEDA), and use Azure Container Registry - without creating paid resources.

**Picture it:** A branch in a shopping centre: the centre provides the building, guards and electricity (managed services). You check what is already there before you bring your own.

**Folder:** [`examples/20-azure-aks`](../examples/20-azure-aks/README.md)

**Do this:**

1. Check what the example needs: `./01-check-prerequisites.sh --profile kind --namespace demo`
2. Set up: `./02-setup.sh --profile kind --namespace demo`
3. Verify: `./03-verify.sh --profile kind --namespace demo`
4. Test: `./04-test.sh --profile kind --namespace demo`
5. Clean up: `./05-cleanup.sh --profile kind --namespace demo`

**You should see:** You see the cluster, its node pools and add-ons. Nothing in Azure is created, changed or deleted by this example; get-aks-credentials writes one context into your kubeconfig.

**Check yourself:** AKS already manages Istio in your cluster. What must you not do, and which script tells you?

**If it fails:** `diagnose-aks`, `check-aks-private-cluster`, `get-aks-diagnostics`

#### Lab 21: Prepare an air-gapped installation

**Goal:** How to list, download, checksum and verify everything an installation needs, so that it can be carried into a network without internet access.

**Picture it:** Stocking a store on an island: you write the list on the mainland, pack every box, seal it, and check every seal on arrival before a single box is opened.

**Folder:** [`examples/21-airgap`](../examples/21-airgap/README.md)

**Do this:**

1. Check what the example needs: `./01-check-prerequisites.sh --profile kind --namespace demo`
2. Set up: `./02-setup.sh --profile kind --namespace demo`
3. Verify: `./03-verify.sh --profile kind --namespace demo`
4. Test: `./04-test.sh --profile kind --namespace demo`
5. Clean up: `./05-cleanup.sh --profile kind --namespace demo`

**You should see:** A folder ./offline-bundle with charts, image archives and checksums that validates. The last three checks tell you which internal settings are still missing.

**Check yourself:** What do the checksums prove, and what do they not prove?

**If it fails:** `validate-offline-bundle`, `check-internal-registry`, `check-internal-repositories`

#### Lab 22: The complete security demonstration

**Goal:** Everything together in 36 steps: PostgreSQL, Istio, Keycloak, the realm, five Java applications, single sign-on, roles, service accounts, and optionally mutual TLS, KEDA and monitoring.

**Picture it:** Opening day of the whole shopping centre: the building is checked, the guards are hired, the membership desk opens, every shop is stocked, and inspectors walk through with a checklist.

**Folder:** [`examples/22-complete-security-demo`](../examples/22-complete-security-demo/README.md)

**Do this:**

1. Check what the example needs: `./01-check-prerequisites.sh --profile kind --namespace demo`
2. Set up: `./02-setup.sh --profile kind --namespace demo`
3. Verify: `./03-verify.sh --profile kind --namespace demo`
4. Test: `./04-test.sh --profile kind --namespace demo`
5. Clean up: `./05-cleanup.sh --profile kind --namespace demo --yes`

**You should see:** verify-complete-demo reports every part as present and ready; the three test suites end with RESULT: PASS.

**Check yourself:** Step 23 failed. How do you continue without starting again from step 1?

**If it fails:** `diagnose-sso`, `diagnose-istio`, `diagnose-keycloak`, `get-deployment-inventory`

#### Lab 23: Upgrade an image without downtime, and go back

**Goal:** How one list holds the image version of every service, how a new version is started next to the old one and tested before any user reaches it, how Istio moves the requests over step by step - and how to go back.

**Picture it:** New till software is tried in one extra checkout lane first. A staff member tests it, then one of ten customers is sent there, then all. If it misbehaves, everybody goes back to the old lanes, which never closed.

**Folder:** [`examples/23-image-upgrade`](../examples/23-image-upgrade/README.md)

**Do this:**

1. Check what the example needs: `./01-check-prerequisites.sh --profile kind --namespace demo`
2. Set up: `./02-setup.sh --profile kind --namespace demo`
3. Verify: `./03-verify.sh --profile kind --namespace demo`
4. Test: `./04-test.sh --profile kind --namespace demo`
5. Clean up: `./05-cleanup.sh --profile kind --namespace demo --yes`

**You should see:** Setup ends with all requests on the new version 1.0.1 while version 1.0.0 still runs. The first test line goes back in seconds; the second upgrades completely, and compare-images says SAME. Cleanup rolls version 1.0.0 out again. The image list then shows 1.0.0 as current and 1.0.1 as previous.

**Check yourself:** While the upgrade was held, going back took seconds. After it was finished, going back took minutes. What was still there the first time?

**If it fails:** `get-image-upgrade-status`, `diagnose-image-pull`, `diagnose-503`, `get-virtual-services`

## 11. Explanation of every command

### `run-basic-demo`

Run the smallest demonstration - check the cluster, create the namespace and deploy the public home page.

The smallest possible shop: one counter, one sign above the door. If this works, the building (the cluster), the delivery of goods (images) and the shop window (the Service) are all in order. Everything else builds on it.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `step prerequisites: check-prerequisites --for core`
  - `step context: check-cluster-connectivity`
  - `step cluster: get-cluster-info`
  - `step namespace: create-namespace --namespace <ns>`
  - `step build-home: build-java-docker-image --name java-home --tag <tag> --build-mode <build-mode>`
  - `step push-home: push-java-docker-image --name java-home --tag <tag>`
  - ... and 3 more (see `--help`)
- **Another example:** `./scripts/46-demos/run-basic-demo.sh --namespace demo --profile kind`

### `run-istio-demo`

Install the service mesh with a gateway and an HTTPS route to the home page (or reuse an existing Istio).

Istio gives the building a reception desk (the gateway) and a guard in front of every room (the sidecar). Visitors enter through the reception only; the guards make sure rooms talk to each other on protected lines.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `step context: check-cluster-connectivity`
  - `step detect: detect-istio-installation`
  - `kubectl get namespace aks-istio-system -o name`
  - `kubectl get deployment istiod --namespace=<istio_namespace> -o name`
  - `step istio-base: install-istio-base`
  - `step istiod: install-istiod`
  - ... and 10 more (see `--help`)
- **Another example:** `./scripts/46-demos/run-istio-demo.sh --namespace demo --profile kind`

### `run-keycloak-demo`

Install PostgreSQL and Keycloak and configure the demonstration realm with its roles, groups, clients and users (or reuse what is there).

Keycloak is the front office of the school: it keeps the list of students, their classes (groups) and what each may do (roles), and it issues the hall passes. PostgreSQL is its filing cabinet.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `step context: check-cluster-connectivity`
  - `step ns-database: create-namespace --namespace <postgres_namespace>`
  - `step ns-identity: create-namespace --namespace <keycloak_namespace>`
  - `step ns-apps: create-namespace --namespace <ns>`
  - `step db-secret: create-postgresql-secret`
  - `kubectl get statefulset postgresql --namespace=<postgres_namespace> -o name`
  - ... and 6 more (see `--help`)
- **Another example:** `./scripts/46-demos/run-keycloak-demo.sh --namespace demo --profile kind`

### `run-sso-demo`

Build and deploy the Java applications with single sign-on and test the sign-in (needs Keycloak; run-keycloak-demo provides it).

Now the school opens: every classroom (application) accepts the hall passes of the front office. One pass is enough for all rooms - that is single sign-on.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get statefulset keycloak --namespace=<keycloak_namespace> -o name`
  - `step sso: configure-sso --namespace <ns>`
  - `step build-<_>: build-java-docker-image --name <_> --tag <tag> --build-mode <build-mode>`
  - `step push-<_>: push-java-docker-image --name <_> --tag <tag>`
  - `step load-<_>: load-java-image-kind --name <_> --tag <tag>`
  - `step deploy-java-home: deploy-java-home --namespace <ns> --tag <tag>`
  - ... and 9 more (see `--help`)
- **Another example:** `./scripts/46-demos/run-sso-demo.sh --namespace demo --profile kind`

### `run-mtls-demo`

Switch on mutual TLS in the mesh step by step and deploy the two Java applications that do mutual TLS themselves.

Mutual TLS means both sides show an ID card before they talk. In the mesh the guards in front of the rooms do that for the applications. The two Java applications show how it works when an application checks the ID cards itself.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get customresourcedefinition peerauthentications.security.istio.io -o name`
  - `step mesh-permissive: enable-mtls-permissive --namespace <ns>`
  - `step mesh-status: get-mtls-status --namespace <ns>`
  - `step mesh-strict: install-istio-security --namespace <ns> --stage mtls`
  - `step mesh-pod: deploy-mesh-test-pod --namespace <ns>`
  - `step mesh-verify: verify-mtls --namespace <ns>`
  - ... and 12 more (see `--help`)
- **Another example:** `./scripts/46-demos/run-mtls-demo.sh --namespace demo --profile kind`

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

### `run-monitoring-demo`

Install Prometheus and Grafana with the demonstration dashboards and alerts (or reuse an existing Prometheus).

Monitoring is the dashboard of a car: speed, fuel, warning lights. Prometheus collects the numbers every few seconds, Grafana draws the dials. Without it you only notice a problem when the car stops.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get customresourcedefinition prometheuses.monitoring.coreos.com -o name`
  - `step prometheus: install-prometheus`
  - `step config: install-monitoring-config`
  - `step targets: get-prometheus-targets`
- **Another example:** `./scripts/46-demos/run-monitoring-demo.sh --profile kind`

### `run-complete-demo`

Run the complete demonstration in 36 steps - cluster checks, PostgreSQL, Istio, Keycloak, the Java applications, security, and optionally mutual TLS, KEDA and monitoring.

Opening a whole shopping centre in one day: check the building, lay the cables, hire the guards, open the front office, stock the shops, switch on the cameras - in the right order, with a checklist. If something goes wrong at step 23, you fix it and continue at step 23, not at the beginning.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `step 01-prerequisites: check-prerequisites --for core`
  - `step 02-context: check-cluster-connectivity`
  - `step 03-cluster: get-cluster-info`
  - `step 03-aks: get-aks-cluster-status --resource-group <resource-group> --cluster <cluster>`
  - `step 04-resources: get-cluster-capacity`
  - `step 05-detect: get-optional-components`
  - ... and 51 more (see `--help`)
- **Another example:** `./scripts/46-demos/run-complete-demo.sh --profile kind --namespace demo --with-monitoring --with-keda --with-mtls`

### `verify-complete-demo`

Check the complete demonstration again without changing anything - applications, sign-in, roles, mesh security and scaling.

A demonstration is like a guided tour of the store for new employees: the same steps, in order, with someone explaining. This script proves that the demonstration steps really work as intended, using evidence instead of assumptions.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `toolkit script: check-java-readiness --namespace <ns> --name <_>`
  - `toolkit script: test-java-api --namespace <ns> --from-pod <from-pod>`
  - `toolkit script: test-client-credentials --namespace <ns> --from-pod <from-pod>`
  - `toolkit script: test-sso-login --namespace <ns> --from-pod <from-pod>`
  - `toolkit script: test-role-access --namespace <ns> --from-pod <from-pod>`
  - `kubectl get customresourcedefinition peerauthentications.security.istio.io -o name`
  - ... and 3 more (see `--help`)
- **Another example:** `./scripts/46-demos/verify-complete-demo.sh --namespace demo --from-pod tk-curl-test`

### `cleanup-complete-demo`

Remove what the complete demonstration installed - by default only in the demonstration namespace.

A demonstration is like a guided tour of the store for new employees: the same steps, in order, with someone explaining. This script removes only what a demonstration created.

- **Kind of operation:** deletes something (asks for `--yes`; preview with `--dry-run`)
- **What it runs for you:**
  - `toolkit script: cleanup-demo --namespace <ns> --demo complete [--include-platform] [--delete-namespace] [--yes] [--dry-run]`
- **Another example:** `./scripts/46-demos/cleanup-complete-demo.sh --namespace demo`

## 12. Expected output

| Script | What you should see |
|---|---|
| `run-basic-demo` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `run-istio-demo` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `run-keycloak-demo` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `run-sso-demo` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `run-mtls-demo` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `run-keda-demo` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `run-monitoring-demo` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `run-complete-demo` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `verify-complete-demo` | The requested information on standard output. Progress and hints go to standard error. |
| `cleanup-complete-demo` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/46-demos/verify-complete-demo.sh --namespace demo` - Check the complete demonstration again without changing anything - applications, sign-in, roles, mesh security and scaling.
- `./scripts/45-cleanup/get-deployment-inventory.sh` - Show what this toolkit has installed in the current cluster, and for which demonstration.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Skipping the verify step. | It is how you know that the next lab can build on this one. |
| Doing the labs in a cluster that others use. | Use your own Kind cluster. Then nothing you break matters. |
| Cleaning up before answering the question. | Look at the running system while you think about it. |
| Copying commands without reading `--help`. | The help of each script explains what it runs and why. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| A step stops. | Read the message; fix the cause; continue with `--from NUMBER`. |
| You do not know what a script does. | `get-script-help` |
| The cluster is out of memory. | `get-cluster-capacity` |
| You want to start over. | `cleanup-complete-demo` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- The labs create demonstration users and a demonstration CA. Never use them outside a test cluster.
- Every lab cleans up only what it created.
- Cleanup asks for `--yes`.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/46-demos/cleanup-complete-demo.sh --namespace demo --dry-run` - Remove what the complete demonstration installed - by default only in the demonstration namespace.

## 18. Official links

- <https://www.keycloak.org/guides>
- <https://istio.io/latest/docs/examples/>
- <https://kubernetes.io/docs/tutorials/>
- <https://kubernetes.io/docs/concepts/overview/>
- <https://istio.io/latest/docs/setup/getting-started/>
- <https://www.keycloak.org/getting-started/getting-started-kube>
- <https://helm.sh/docs/helm/helm_uninstall/>
- <https://kubernetes.io/docs/concepts/architecture/garbage-collection/>

---

Next: [Image List and Upgrades](46-Image-List-and-Upgrades.md) - Back to the [list of guides](README.md).
