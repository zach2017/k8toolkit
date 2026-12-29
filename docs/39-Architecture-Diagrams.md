# Architecture Diagrams

> Every diagram of the toolkit in one place: architecture, flows and step-by-step sequences.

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

A diagram is a map. This guide collects all maps of the platform: how the parts are arranged, and in which order they talk to each other when someone signs in, calls an API or signs out.

## 2. Why it matters

When several people talk about "the gateway" or "the token", a shared picture prevents a lot of misunderstanding. And a sequence diagram shows at once which step of a login is failing.

## 3. How it works

The diagrams are written in Mermaid, a text format. GitHub, GitLab, Azure DevOps and many editors draw them directly from the text. Every diagram is also a file in `docs/diagrams/`.

Two kinds are used: **flowcharts** show parts and their connections; **sequence diagrams** show messages in order, from top to bottom.

## 4. Grocery store analogy

Optional components are like extra counters a store may add (a coffee bar, a pharmacy): useful, but the store runs without them.

## 5. School analogy

Optional components are like after-school clubs: useful, but the school runs without them.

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

- A Markdown viewer that draws Mermaid (most do), or the Mermaid live editor.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Nothing to install. Open this file in your Git platform or editor.
2. To change a diagram, edit `tools/docs_content.py` and run `tools/build-docs.py`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

This topic has no settings of its own. The general settings (profile, context, namespace, timeout, output format) are explained in [04-Configuration-Profiles.md](04-Configuration-Profiles.md).

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| List every workload controller in the cluster with replicas and images | `./scripts/02-cluster/get-cluster-inventory.sh --output csv --output-file ./reports/inventory.csv` | `scripts\02-cluster\get-cluster-inventory.bat --output csv --output-file .\reports/inventory.csv` |
| Summarise the networking objects of a namespace or of the whole cluster | `./scripts/11-networking/get-network-summary.sh --namespace demo` | `scripts\11-networking\get-network-summary.bat --namespace demo` |
| List the Istio workloads (control plane, gateways, CNI, ztunnel) with readiness and image | `./scripts/20-istio/get-istio-components.sh` | `scripts\20-istio\get-istio-components.bat` |
| Write the complete set of reports as HTML pages with an index - cluster, namespace, network, storage, security, Istio, mutual TLS, Keycloak and KEDA | `./scripts/44-reporting/generate-full-platform-report.sh --namespace demo` | `scripts\44-reporting\generate-full-platform-report.bat --namespace demo` |

### All diagrams

Each diagram is also a file in `docs/diagrams/` (Mermaid source). GitHub, GitLab, Azure DevOps and most Markdown viewers draw them directly.

#### How a script of this toolkit works

```mermaid
flowchart LR
  U["You"] -->|"Linux, macOS"| SH["task.sh"]
  U -->|"Windows"| BAT["task.bat"]
  BAT --> PS["task.ps1"]
  SH --> LB["lib/bash"]
  PS --> LP["lib/powershell"]
  LB --> T["kubectl, helm, docker, az"]
  LP --> T
  T --> K["Kubernetes cluster"]
  R["registry/*.yaml"] -->|"tools/generate.py"| SH
  R -->|"tools/generate.py"| PS
  R -->|"tools/generate.py"| IDX["SCRIPT-INDEX"]
```

#### Where a setting comes from

```mermaid
flowchart TB
  A["1. Option on the command line"] --> W["Value that is used"]
  B["2. Environment variable"] --> W
  C["3. Profile file config/NAME.env"] --> W
  D["4. Built-in default config/defaults.env"] --> W
  A -. "wins over" .-> B
  B -. "wins over" .-> C
  C -. "wins over" .-> D
```

#### Kubernetes architecture

```mermaid
flowchart TB
  subgraph CP["Control plane"]
    API["API server"]
    ETCD[("etcd")]
    SCH["Scheduler"]
    CM["Controller manager"]
    API --- ETCD
    SCH --> API
    CM --> API
  end
  subgraph N1["Worker node 1"]
    K1["kubelet"]
    P1["Pod"]
    P2["Pod"]
  end
  subgraph N2["Worker node 2"]
    K2["kubelet"]
    P3["Pod"]
  end
  U["kubectl and this toolkit"] --> API
  API --> K1
  API --> K2
  K1 --> P1
  K1 --> P2
  K2 --> P3
```

#### Namespace organization

```mermaid
flowchart TB
  subgraph C["Cluster"]
    subgraph SYS["kube-system (protected)"]
      DNS["CoreDNS"]
    end
    subgraph IS["istio-system"]
      ISTIOD["istiod"]
    end
    subgraph IG["istio-ingress"]
      GW["Ingress gateway"]
    end
    subgraph ID["identity"]
      KC["Keycloak"]
    end
    subgraph DB["database"]
      PG[("PostgreSQL")]
    end
    subgraph DEMO["demo"]
      APPS["Java applications"]
    end
    subgraph MON["monitoring"]
      PROM["Prometheus and Grafana"]
    end
    subgraph KEDA["keda"]
      KO["KEDA operator"]
    end
  end
  GW --> APPS
  APPS --> KC
  KC --> PG
  PROM -. "scrapes" .-> APPS
  KO -. "scales" .-> APPS
```

#### Application deployments

```mermaid
flowchart LR
  H["Helm chart java-application"] --> D["Deployment"]
  H --> S["Service"]
  H --> SA["ServiceAccount"]
  H --> CMAP["ConfigMap"]
  H --> NP["NetworkPolicy"]
  D --> RS["ReplicaSet"]
  RS --> P1["Pod 1"]
  RS --> P2["Pod 2"]
  SEC["Secret client-oidc"] -. "mounted as environment" .-> P1
  SEC -.-> P2
  S --> P1
  S --> P2
```

#### Service-to-pod routing

```mermaid
flowchart LR
  C["Caller pod"] -->|"1. asks DNS for java-api-server"| DNS["CoreDNS"]
  DNS -->|"2. answers with the Service address"| C
  C -->|"3. calls the Service"| S["Service java-api-server"]
  S -->|"4. picks a ready pod"| E["EndpointSlice"]
  E --> P1["Pod A (ready)"]
  E --> P2["Pod B (ready)"]
  E -. "not used" .-> P3["Pod C (not ready)"]
```

#### Istio installation

```mermaid
flowchart TB
  A["1. install-istio-base"] -->|"custom resource definitions"| B["2. install-istiod"]
  B -->|"control plane in istio-system"| C["3. install-istio-gateway"]
  C -->|"gateway in istio-ingress"| D["4. enable-sidecar-injection"]
  D -->|"label on the namespace"| E["5. restart-injected-deployment"]
  E --> F["Pods now have a sidecar"]
  V["verify-istio-base, verify-istiod, verify-istio-gateway"] -. "check after each step" .-> B
```

#### Istio ingress routing

```mermaid
flowchart LR
  B["Browser"] -->|"HTTPS"| LB["Load balancer or port"]
  LB --> GW["Istio ingress gateway"]
  GW -->|"host home.demo.local"| H["java-home"]
  GW -->|"host app.demo.local"| W["java-web-client"]
  GW -->|"host api.demo.local"| A["java-api-server"]
  GW -->|"host admin.demo.local"| AD["java-admin"]
  GW -->|"host keycloak.demo.local"| KC["Keycloak"]
  G["Gateway resource"] -. "which hosts and ports" .-> GW
  VS["VirtualService resources"] -. "which host goes where" .-> GW
```

#### Istio sidecar communication

```mermaid
flowchart LR
  subgraph PA["Pod A"]
    A["Application A"] --> SA["Sidecar proxy"]
  end
  subgraph PB["Pod B"]
    SB["Sidecar proxy"] --> B["Application B"]
  end
  SA ==>|"mutual TLS"| SB
  I["istiod"] -. "certificates and rules" .-> SA
  I -. "certificates and rules" .-> SB
```

#### mTLS certificate flow

```mermaid
sequenceDiagram
  participant CA as Certificate authority
  participant C as Client
  participant S as Server
  CA-->>C: client certificate
  CA-->>S: server certificate
  C->>S: hello
  S-->>C: server certificate
  Note over C: checks issuer, host name, dates
  S->>C: please show your certificate
  C-->>S: client certificate
  Note over S: checks issuer, dates, allowed name
  C->>S: request, now encrypted
  S-->>C: answer, now encrypted
```

#### Mutual TLS between two Java applications

```mermaid
flowchart TB
  CA["Demonstration CA"] -. "signs" .-> S1["Secret java-mtls-client-tls"]
  CA -. "signs" .-> S2["Secret java-mtls-server-tls"]
  S1 -.-> CL
  S2 -.-> SV
  subgraph CL["java-mtls-client"]
    CK["client key and certificate"]
    CT["trusted CA"]
  end
  subgraph SV["java-mtls-server (port 8443)"]
    SK["server key and certificate"]
    ST["trusted CA and allowed client names"]
  end
  CL ==>|"HTTPS with client certificate"| SV
```

#### Keycloak authentication

```mermaid
flowchart TB
  subgraph KC["Keycloak"]
    R["Realm demorealm"]
    R --> RO["Roles: admin, developer, user, viewer, service-reader, service-writer"]
    R --> G["Groups: administrators, developers, users, viewers"]
    R --> CL["Clients: java-web-client, java-admin, java-api-server, java-service-client"]
    R --> US["Users: admin, developer, user1, viewer"]
  end
  PG[("PostgreSQL")] --- KC
  B["Browser"] -->|"signs in"| KC
  SVC["Service"] -->|"client credentials"| KC
  KC -->|"signed tokens"| APP["Applications"]
```

#### OpenID Connect login (browser authentication)

```mermaid
sequenceDiagram
  participant B as Browser
  participant W as java-web-client
  participant K as Keycloak
  B->>W: GET /profile (no session)
  W-->>B: redirect to Keycloak with code_challenge
  B->>K: login page
  K-->>B: form
  B->>K: user name and password
  K-->>B: redirect back with a one-time code
  B->>W: GET /login/oauth2/code/keycloak with the code
  W->>K: exchange the code, send code_verifier and client secret
  K-->>W: ID token, access token, refresh token
  W-->>B: session cookie, then the page
```

#### Token exchange (authorization code for tokens)

```mermaid
sequenceDiagram
  participant W as Web application
  participant K as Keycloak token endpoint
  W->>K: POST code, redirect_uri, client_id, client_secret, code_verifier
  Note over K: checks the code, the client and the PKCE verifier
  K-->>W: access token (short life)
  K-->>W: ID token (who signed in)
  K-->>W: refresh token (gets new access tokens)
  Note over W: tokens stay on the server, the browser only gets a session cookie
```

#### API access with an access token

```mermaid
sequenceDiagram
  participant W as java-web-client
  participant G as Mesh sidecar
  participant A as java-api-server
  participant K as Keycloak
  W->>G: GET /api/products with Bearer token
  G->>A: forwards the request
  A->>K: fetch signing keys once (JWKS)
  K-->>A: public keys
  Note over A: checks signature, issuer, audience, expiry
  Note over A: maps roles to permissions
  A-->>W: 200 with data, or 401 or 403
```

#### OAuth Client Credentials (service-to-service)

```mermaid
sequenceDiagram
  participant S as java-service-client
  participant K as Keycloak
  participant A as java-api-server
  S->>K: POST client_id and client_secret, grant client_credentials
  K-->>S: access token with role service-reader
  S->>A: GET /api/products with Bearer token
  Note over A: checks the token and the role
  A-->>S: 200 with data
  S->>A: POST /api/products with the same token
  A-->>S: 403, the role may not write
```

#### Logout

```mermaid
sequenceDiagram
  participant B as Browser
  participant W as java-web-client
  participant K as Keycloak
  B->>W: POST /logout
  Note over W: ends the local session
  W-->>B: redirect to Keycloak end_session with id_token_hint
  B->>K: end session
  Note over K: ends the single sign-on session
  K-->>B: redirect to the home page
  B->>W: GET /profile
  W-->>B: redirect to Keycloak login again
```

#### JWT validation

```mermaid
flowchart TB
  T["Request with Bearer token"] --> S{"Signature made with a Keycloak key?"}
  S -->|"no"| R401["401 Unauthorized"]
  S -->|"yes"| I{"Issuer is the realm?"}
  I -->|"no"| R401
  I -->|"yes"| A{"Audience contains java-api-server?"}
  A -->|"no"| R401
  A -->|"yes"| E{"Not expired?"}
  E -->|"no"| R401
  E -->|"yes"| P{"Role allows this action?"}
  P -->|"no"| R403["403 Forbidden"]
  P -->|"yes"| OK["200 OK"]
```

#### Spring Security in the demonstration applications

```mermaid
flowchart LR
  REQ["HTTP request"] --> FC["Security filter chain"]
  FC --> PUB{"Public path?"}
  PUB -->|"yes"| CTRL["Controller"]
  PUB -->|"no"| KIND{"Which application?"}
  KIND -->|"web client, admin"| LOGIN["oauth2Login: session or redirect to Keycloak"]
  KIND -->|"API"| RS["oauth2ResourceServer: validate JWT"]
  KIND -->|"mTLS server"| X["x509: client certificate"]
  LOGIN --> AUTHZ["Authorization rules"]
  RS --> AUTHZ
  X --> AUTHZ
  AUTHZ -->|"allowed"| CTRL
  AUTHZ -->|"denied"| DENY["401 or 403"]
```

#### Role-based authorization

```mermaid
flowchart LR
  V["viewer"] --> RP["read products"]
  U["user"] --> RP
  U --> RI["read inventory"]
  D["developer"] --> RP
  D --> RI
  D --> WP["create and update products"]
  AD["admin"] --> RP
  AD --> RI
  AD --> WP
  AD --> DP["delete products"]
  AD --> ST["admin status"]
  SR["service-reader"] --> RP
  SW["service-writer"] --> RP
  SW --> WP
```

#### KEDA scaling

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

#### Prometheus monitoring

```mermaid
flowchart LR
  APP["Java applications /actuator/prometheus"] --> PROM["Prometheus"]
  ISTIO["Istio proxies"] --> PROM
  KSM["kube-state-metrics"] --> PROM
  NODE["node-exporter and kubelet"] --> PROM
  KEDA["KEDA"] --> PROM
  SM["ServiceMonitor and PodMonitor"] -. "what to scrape" .-> PROM
  PROM --> GRAF["Grafana dashboards"]
  PROM --> AL["Alert rules"]
  PROM --> Q["query-prometheus"]
  PROM --> KS["KEDA Prometheus scaler"]
```

#### Kiali and tracing

```mermaid
flowchart LR
  P["Sidecar proxies"] -->|"spans"| OT["OpenTelemetry collector"]
  J["Java agent"] -->|"spans"| OT
  OT --> JA["Jaeger"]
  PROM["Prometheus"] --> KI["Kiali"]
  ISTIOD["istiod"] --> KI
  JA --> KI
  KI --> U["You: a map of who calls whom"]
```

#### Azure AKS networking

```mermaid
flowchart TB
  I["Internet"] --> PIP["Azure public IP"]
  PIP --> ALB["Azure Load Balancer"]
  subgraph VNET["Virtual network"]
    subgraph SUB["Node subnet"]
      ALB --> GW["Istio ingress gateway pods"]
      GW --> PODS["Application pods"]
    end
  end
  PODS --> ACR["Azure Container Registry (image pull)"]
  PODS --> KV["Azure Key Vault (optional)"]
  AAD["Microsoft Entra ID"] -. "who may use kubectl" .-> API["AKS API server (managed)"]
  API --> SUB
```

#### Backup and restore

```mermaid
flowchart LR
  NS["Namespace"] -->|"backup-namespace"| B["Backup folder"]
  B --> M["Manifests without status"]
  B --> SN["Secret names (values only when asked, encrypted)"]
  B --> SUM["SHA256 checksums"]
  B -->|"validate-backup"| OK{"Complete and unchanged?"}
  OK -->|"yes"| R["restore-namespace --dry-run, then --yes"]
  OK -->|"no"| STOP["Do not restore"]
  R --> NS2["Namespace (same or new)"]
  R -->|"verify-restore"| V["Compare with the backup"]
```

#### Air-gapped deployment

```mermaid
flowchart TB
  subgraph OUT["Outside: a computer with internet access"]
    L["1. list-required-charts, list-required-images"] --> D["2. download and export"]
    D --> BUN["3. generate-offline-bundle with checksums"]
  end
  BUN ==>|"carried in on trusted media"| VAL
  subgraph IN["Inside: the network without internet"]
    VAL["4. validate-offline-bundle"] --> IMP["5. import-image-archives"]
    IMP --> MIR["6. mirror-container-images, mirror-helm-charts"]
    MIR --> REG["Internal registry"]
    REG --> INST["7. install scripts with --profile airgap"]
    INST --> CL["Cluster"]
  end
```

#### Troubleshooting flow

```mermaid
flowchart TB
  S["Something does not work"] --> A{"Does the cluster answer?"}
  A -->|"no"| A1["check-cluster-connectivity"]
  A -->|"yes"| B{"Are the pods ready?"}
  B -->|"no"| B1["diagnose-pod, diagnose-deployment"]
  B -->|"yes"| C{"Does the Service have endpoints?"}
  C -->|"no"| C1["diagnose-service"]
  C -->|"yes"| D{"Does the request reach the gateway?"}
  D -->|"no"| D1["diagnose-ingress-gateway"]
  D -->|"yes"| E{"Which status code?"}
  E -->|"401 or 403"| E1["diagnose-401, diagnose-403"]
  E -->|"404"| E2["diagnose-404"]
  E -->|"502, 503, 504"| E3["diagnose-502, diagnose-503, diagnose-504"]
```

#### Test suites

```mermaid
flowchart LR
  ALL["run-all-tests"] --> U["run-unit-tests"]
  ALL --> H["run-helm-tests"]
  ALL --> X["run-cross-platform-tests"]
  ALL --> J["run-java-tests"]
  ALL --> I["run-integration-tests"]
  ALL --> SEC["run-security-tests"]
  ALL --> SSO["run-sso-tests"]
  ALL --> M["run-mtls-tests"]
  ALL --> K["run-keda-tests"]
  U -. "no cluster" .-> R["output/test-results"]
  H -. "no cluster" .-> R
  X -. "no cluster" .-> R
  J -. "needs JDK 25" .-> R
  I -. "needs a test cluster" .-> R
  SEC -. "needs a test cluster" .-> R
  SSO -. "needs a test cluster" .-> R
  M -. "needs a test cluster" .-> R
  K -. "needs a test cluster" .-> R
  R --> G["generate-test-report"]
```

#### Complete platform architecture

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

#### Two lanes: the version in use and the version on trial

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

#### What upgrade-image does, step by step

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

#### Where an upgrade can stand, and the way back from each place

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

## 11. Explanation of every command

### `get-cluster-inventory`

List every workload controller in the cluster with replicas and images.

Workloads are the different kinds of staffing plans in the store: permanent counters, one-off tasks and scheduled chores. This script reads the current workloads and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployments,statefulsets,daemonsets [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/02-cluster/get-cluster-inventory.sh --selector app.kubernetes.io/managed-by=Helm`

### `get-network-summary`

Summarise the networking objects of a namespace or of the whole cluster.

Networking is like the aisles, doors and phone lines of the store: the paths people and messages travel. This script reads the current network paths and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get services -o go-template=<fields>`
- **Another example:** `./scripts/11-networking/get-network-summary.sh --all-namespaces`

### `get-istio-components`

List the Istio workloads (control plane, gateways, CNI, ztunnel) with readiness and image.

Istio is like the internal traffic and security system of the store: it guides every trolley and checks every badge between departments. This script reads the current Istio components and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployments,daemonsets --all-namespaces --selector=app in (istiod,istio-ingressgateway,istio-egressgateway,istio-cni-node,ztunnel,aks-istio-ingressgateway-external,aks-istio-ingressgateway-internal) -o go-template=<columns>`
- **Another example:** `./scripts/20-istio/get-istio-components.sh --output json`

### `generate-full-platform-report`

Write the complete set of reports as HTML pages with an index - cluster, namespace, network, storage, security, Istio, mutual TLS, Keycloak and KEDA.

A report is like the end-of-day summary for the manager: the important numbers on one page. This script collects information about the reports and writes a report you can save or share.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `mkdir -p <dir>`
  - `toolkit script: generate-cluster-health-report --output html --output-file <dir>/cluster-health.html [--context=<ctx>]`
  - `toolkit script: generate-namespace-report --namespace <ns> --output html --output-file <dir>/namespace.html [--context=<ctx>]`
  - `toolkit script: generate-error-report --namespace <ns> --output html --output-file <dir>/errors.html [--context=<ctx>]`
  - `toolkit script: generate-network-report --namespace <ns> --output html --output-file <dir>/network.html [--context=<ctx>]`
  - `toolkit script: generate-storage-report --namespace <ns> --output html --output-file <dir>/storage.html [--context=<ctx>]`
  - ... and 5 more (see `--help`)
- **Another example:** `./scripts/44-reporting/generate-full-platform-report.sh --namespace demo --output-dir /tmp/reports`

## 12. Expected output

| Script | What you should see |
|---|---|
| `get-cluster-inventory` | A table with one row per item. Columns: KIND, NAMESPACE, NAME, DESIRED, READY, IMAGES, AGE. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `get-network-summary` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-istio-components` | A table with one row per item. Columns: NAMESPACE, KIND, NAME, READY, REVISION, IMAGE. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `generate-full-platform-report` | The requested information on standard output. Progress and hints go to standard error. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/02-cluster/get-cluster-inventory.sh --output csv --output-file ./reports/inventory.csv` - List every workload controller in the cluster with replicas and images.
- `./scripts/20-istio/get-istio-status.sh` - Show a one-page health summary of the mesh - control plane, gateways, CRDs, injection and proxies.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Treating a diagram as the truth. | It shows the design. Your cluster shows the truth: compare with `get-cluster-inventory`. |
| One diagram for everything. | Use the small ones. Each answers one question. |
| Reading a sequence diagram from left to right. | Read it from top to bottom: each line is the next message. |
| Out-of-date pictures in slides. | Link to this file instead of copying pictures. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| A diagram is not drawn. | Your viewer does not support Mermaid: paste the text into the Mermaid live editor. |
| Reality differs from the diagram. | `get-cluster-inventory` |
| You need the current traffic map. | `get-kiali-status` |
| You need the routes as they are. | `check-gateway-routes` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Architecture diagrams of your real platform show attackers where to look. Share them inside your organisation only.
- The diagrams here show the demonstration, not your production.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Nothing to clean up.

## 18. Official links

- <https://docs.github.com/get-started/writing-on-github/working-with-advanced-formatting/creating-diagrams>
- <https://mermaid.js.org/intro/>
- <https://kubernetes.io/docs/concepts/overview/components/>
- <https://kubernetes.io/docs/tasks/debug/debug-cluster/>
- <https://kubernetes.io/docs/reference/using-api/health-checks/>
- <https://kubernetes.io/docs/concepts/services-networking/>
- <https://kubernetes.io/docs/concepts/services-networking/network-policies/>
- <https://gateway-api.sigs.k8s.io/>
- <https://kubernetes.io/docs/tasks/debug/debug-application/debug-service/>
- <https://istio.io/latest/docs/setup/install/helm/>

---

Next: [Glossary](40-Glossary.md) - Back to the [list of guides](README.md).
