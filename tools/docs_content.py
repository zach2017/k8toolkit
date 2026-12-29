"""docs_content.py - the hand-written part of the guides in docs/.

build-docs.py turns this into Markdown. Keep sentences short and words plain:
the guides are written for readers at a middle-school reading level.
`script-name` in back-quotes must be a real script; the builder checks it.
"""

SCRIPT_VERBS = ('get', 'check', 'create', 'delete', 'install', 'uninstall', 'upgrade', 'describe', 'diagnose', 'test', 'verify',
                'generate', 'configure', 'deploy', 'restart', 'scale', 'watch', 'list', 'export', 'import', 'backup', 'restore',
                'rotate', 'enable', 'disable', 'run', 'cleanup', 'validate', 'build', 'push', 'load', 'query', 'search',
                'mirror', 'download', 'rewrite', 'display', 'initialize', 'select', 'switch', 'collect', 'analyze',
                'start', 'stop', 'set', 'shift', 'promote', 'rollback', 'compare')
# Words in back-quotes that look like script names but are something else.
NOT_SCRIPTS = set('''
check-run create-namespace get-credentials use-context get-contexts run-as-user list-types
'''.split())

DIAGRAMS = {}


def dia(key, title, src):
    DIAGRAMS[key] = (title, src)


dia('toolkit-structure', 'How a script of this toolkit works', '''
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
''')
dia('config-precedence', 'Where a setting comes from', '''
flowchart TB
  A["1. Option on the command line"] --> W["Value that is used"]
  B["2. Environment variable"] --> W
  C["3. Profile file config/NAME.env"] --> W
  D["4. Built-in default config/defaults.env"] --> W
  A -. "wins over" .-> B
  B -. "wins over" .-> C
  C -. "wins over" .-> D
''')
dia('kubernetes-architecture', 'Kubernetes architecture', '''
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
''')
dia('namespace-organization', 'Namespace organization', '''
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
''')
dia('application-deployments', 'Application deployments', '''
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
''')
dia('service-to-pod-routing', 'Service-to-pod routing', '''
flowchart LR
  C["Caller pod"] -->|"1. asks DNS for java-api-server"| DNS["CoreDNS"]
  DNS -->|"2. answers with the Service address"| C
  C -->|"3. calls the Service"| S["Service java-api-server"]
  S -->|"4. picks a ready pod"| E["EndpointSlice"]
  E --> P1["Pod A (ready)"]
  E --> P2["Pod B (ready)"]
  E -. "not used" .-> P3["Pod C (not ready)"]
''')
dia('istio-installation', 'Istio installation', '''
flowchart TB
  A["1. install-istio-base"] -->|"custom resource definitions"| B["2. install-istiod"]
  B -->|"control plane in istio-system"| C["3. install-istio-gateway"]
  C -->|"gateway in istio-ingress"| D["4. enable-sidecar-injection"]
  D -->|"label on the namespace"| E["5. restart-injected-deployment"]
  E --> F["Pods now have a sidecar"]
  V["verify-istio-base, verify-istiod, verify-istio-gateway"] -. "check after each step" .-> B
''')
dia('istio-ingress-routing', 'Istio ingress routing', '''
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
''')
dia('istio-sidecar-communication', 'Istio sidecar communication', '''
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
''')
dia('mtls-certificate-flow', 'mTLS certificate flow', '''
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
''')
dia('java-mtls', 'Mutual TLS between two Java applications', '''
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
''')
dia('keycloak-authentication', 'Keycloak authentication', '''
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
''')
dia('oidc-login', 'OpenID Connect login (browser authentication)', '''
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
''')
dia('seq-token-exchange', 'Token exchange (authorization code for tokens)', '''
sequenceDiagram
  participant W as Web application
  participant K as Keycloak token endpoint
  W->>K: POST code, redirect_uri, client_id, client_secret, code_verifier
  Note over K: checks the code, the client and the PKCE verifier
  K-->>W: access token (short life)
  K-->>W: ID token (who signed in)
  K-->>W: refresh token (gets new access tokens)
  Note over W: tokens stay on the server, the browser only gets a session cookie
''')
dia('seq-api-access', 'API access with an access token', '''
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
''')
dia('oauth-client-credentials', 'OAuth Client Credentials (service-to-service)', '''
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
''')
dia('seq-logout', 'Logout', '''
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
''')
dia('jwt-validation', 'JWT validation', '''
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
''')
dia('spring-security', 'Spring Security in the demonstration applications', '''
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
''')
dia('role-based-authorization', 'Role-based authorization', '''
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
''')
dia('keda-scaling', 'KEDA scaling', '''
flowchart TB
  SRC["Signal: CPU, queue length, Prometheus query, schedule"] --> KO["KEDA operator"]
  SO["ScaledObject: the rules"] -.-> KO
  KO -->|"0 to 1 and 1 to 0"| D["Deployment"]
  KO --> MS["KEDA metrics server"]
  MS --> HPA["HorizontalPodAutoscaler (made by KEDA)"]
  HPA -->|"1 to many"| D
  D --> P["Pods"]
''')
dia('prometheus-monitoring', 'Prometheus monitoring', '''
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
''')
dia('tracing', 'Kiali and tracing', '''
flowchart LR
  P["Sidecar proxies"] -->|"spans"| OT["OpenTelemetry collector"]
  J["Java agent"] -->|"spans"| OT
  OT --> JA["Jaeger"]
  PROM["Prometheus"] --> KI["Kiali"]
  ISTIOD["istiod"] --> KI
  JA --> KI
  KI --> U["You: a map of who calls whom"]
''')
dia('aks-networking', 'Azure AKS networking', '''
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
''')
dia('backup-and-restore', 'Backup and restore', '''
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
''')
dia('airgap-deployment', 'Air-gapped deployment', '''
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
''')
dia('troubleshooting-flow', 'Troubleshooting flow', '''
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
''')
dia('test-suites', 'Test suites', '''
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
''')
dia('complete-platform', 'Complete platform architecture', '''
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
''')

GLOSSARY = [
    ('access token', 'A short-lived, signed pass that a program shows to an API.'),
    ('air gap', 'A network that has no connection to the internet.'),
    ('audience', 'The field in a token that says which API the token is for.'),
    ('authorization code', 'A one-time code Keycloak gives the browser after sign-in; the application swaps it for tokens.'),
    ('chart', 'A Helm package: templates plus default values for one application.'),
    ('client (Keycloak)', 'An application that is registered in Keycloak and may ask for tokens.'),
    ('client credentials', 'The way a program without a user signs in: with its own client id and secret.'),
    ('context', 'One entry in the kubeconfig: a cluster, a user and a default namespace.'),
    ('CRD', 'Custom resource definition: a new kind of object added to Kubernetes, for example VirtualService.'),
    ('dry run', 'A preview. The API server checks the change but stores nothing.'),
    ('exit code', 'The number a script returns when it ends. 0 means success.'),
    ('gateway', 'The managed entrance for traffic from outside into the mesh.'),
    ('ID token', 'A signed note that tells the application who signed in.'),
    ('issuer', 'The field in a token that says who issued it: the address of the realm.'),
    ('JWKS', 'The list of public keys that verify token signatures.'),
    ('JWT', 'JSON Web Token: a signed token with three parts separated by dots.'),
    ('kubeconfig', 'The file that tells kubectl which clusters exist and how to sign in.'),
    ('mesh', 'All pods that have an Istio sidecar and follow the same rules.'),
    ('mTLS', 'Mutual TLS: both sides of a connection show a certificate.'),
    ('PKCE', 'Proof Key for Code Exchange: a secret made up for one sign-in, so that a stolen code is useless.'),
    ('profile', 'A file with settings for one environment, for example config/kind.env.'),
    ('realm', 'One closed world in Keycloak with its own users, roles and clients.'),
    ('refresh token', 'A token that gets new access tokens without asking the user again.'),
    ('release', 'One installation of a Helm chart, with a name and a history.'),
    ('ScaledObject', 'The KEDA object that says what to scale, on which signal, between which limits.'),
    ('sidecar', 'The helper container (Envoy proxy) that Istio adds to a pod.'),
    ('SPIFFE identity', 'The name in a mesh certificate: spiffe://cluster.local/ns/NAMESPACE/sa/SERVICEACCOUNT.'),
    ('VirtualService', 'The Istio object that says which host and path go to which Service.'),
]

KUBECTL_WORDS = {
    'get': 'Reads objects and prints them. It never changes anything. The toolkit asks for exactly the fields it shows (`-o go-template`), so the output is the same on every platform.',
    'describe': 'Prints the long, human-readable description of one object, including its recent events.',
    'apply': 'Creates an object or updates it to match a manifest. Running it twice is safe. With `--dry-run=server` the API server only checks the manifest.',
    'create': 'Creates an object. The toolkit mostly uses it with `--dry-run=client -o yaml` to build a manifest that is then sent with `apply`.',
    'delete': 'Deletes objects. Every script that uses it asks for `--yes` and refuses protected namespaces.',
    'logs': 'Prints what a container wrote to its output.',
    'exec': 'Runs a command inside a container. The test scripts use it to call services from inside the cluster.',
    'rollout': 'Controls a rolling update: status, history, restart, undo, pause, resume.',
    'scale': 'Sets the number of replicas.',
    'label': 'Adds, changes or removes a label.',
    'annotate': 'Adds, changes or removes an annotation.',
    'patch': 'Changes a few fields of an object.',
    'wait': 'Waits until an object reaches a condition, with a time limit.',
    'top': 'Shows CPU and memory use. Needs metrics-server.',
    'auth': 'Asks the API server what an account may do (`can-i`, `whoami`).',
    'config': 'Reads or changes the kubeconfig file on this computer. Only the context scripts change it.',
    'port-forward': 'Opens a local port that leads to a pod or Service. It ends when you press Ctrl+C.',
    'cp': 'Copies a file to or from a container.',
    'cordon': 'Marks a node so that no new pods are placed on it.',
    'uncordon': 'Allows new pods on a node again.',
    'drain': 'Moves the pods off a node, respecting PodDisruptionBudgets.',
    'taint': 'Adds or removes a taint on a node.',
    'version': 'Prints the version of kubectl and of the cluster.',
    'api-resources': 'Lists the kinds of objects the cluster knows.',
    'api-versions': 'Lists the API versions the cluster serves.',
    'cluster-info': 'Prints the addresses of the control plane.',
    'run': 'Starts one pod. The toolkit uses it only for short-lived test pods.',
    'events': 'Lists events, newest last.',
    'set': 'Changes one field of a workload, for example the image.',
    'debug': 'Starts a temporary helper container next to a running one.',
    'diff': 'Shows what `apply` would change.',
    'kustomize': 'Renders a kustomization.',
    'certificate': 'Approves or denies certificate signing requests.',
    'expose': 'Creates a Service for a workload.',
    'autoscale': 'Creates a HorizontalPodAutoscaler.',
    'replace': 'Replaces an object with a new manifest.',
    'explain': 'Prints the documentation of a field.',
}
HELM_WORDS = {
    'upgrade': 'Installs a chart, or upgrades the release when it exists (`upgrade --install`). The toolkit always pins the chart version and waits until the workload is ready.',
    'install': 'Installs a chart as a new release.',
    'uninstall': 'Removes a release and the objects it created. Asks for `--yes`.',
    'list': 'Lists releases.',
    'status': 'Shows the state of one release.',
    'history': 'Shows the revisions of a release.',
    'rollback': 'Returns a release to an earlier revision.',
    'get': 'Reads something from a release: its values, its manifest or its notes.',
    'template': 'Renders a chart on this computer without talking to the cluster.',
    'lint': 'Checks a chart for mistakes.',
    'repo': 'Adds, lists, updates or removes chart repositories on this computer.',
    'search': 'Searches chart repositories.',
    'show': 'Shows the default values or the description of a chart.',
    'pull': 'Downloads a chart archive.',
    'push': 'Uploads a chart archive to an OCI registry.',
    'package': 'Packs a chart folder into an archive.',
    'test': 'Runs the test pods of a release.',
    'version': 'Prints the version of Helm.',
    'dependency': 'Downloads the charts a chart depends on.',
    'diff': 'Shows what an upgrade would change (needs the helm-diff plugin).',
    'registry': 'Signs in to or out of an OCI registry.',
    'plugin': 'Lists or manages Helm plugins.',
}

LAB_QUESTIONS = {
    '01-cluster-health': 'Which context were you connected to, and how did you find out without changing anything?',
    '02-simple-deployment': 'You deleted one pod by hand. Why is there a new one a few seconds later, and who started it?',
    '03-service-networking': 'Why do callers use the Service name and not the address of a pod?',
    '04-java-application': 'The pod is Running but not Ready. Which two scripts show you why?',
    '05-istio-installation': 'Why are there three installation steps, and what would break if you skipped the first?',
    '06-istio-routing': 'Two routes claim the same host and path. Which script finds that, and why is it a problem?',
    '07-istio-mtls': 'Why does one successful request not prove that mutual TLS is on?',
    '08-postgresql': 'Where is the database password stored, and why was it never typed on a command line?',
    '09-keycloak': 'What is the difference between the internal address of Keycloak and the issuer in a token?',
    '10-keycloak-realm': 'You run the realm installation a second time. Why do the user passwords and client secrets stay the same?',
    '11-java-oidc': 'The API answers 401 for a token with the wrong audience. What does "audience" protect against?',
    '12-single-sign-on': 'Why does the second application not ask for the password again?',
    '13-role-based-access': 'Which role may delete a product, and where in the code is that written down?',
    '14-service-to-service': 'The service has no user. Whose roles are in its token?',
    '15-java-mtls': 'What is the difference between mutual TLS from the mesh and mutual TLS in the Java application itself?',
    '16-keda-autoscaling': 'Why must a Deployment never have a ScaledObject and a separate HorizontalPodAutoscaler at the same time?',
    '17-prometheus-monitoring': 'A query returns nothing. Why is that not proof that everything is healthy?',
    '18-troubleshooting': 'What is the difference between a confirmed error and a possible cause?',
    '19-backup-restore': 'Why are Secret values left out of a backup unless you ask for them?',
    '20-azure-aks': 'AKS already manages Istio in your cluster. What must you not do, and which script tells you?',
    '21-airgap': 'What do the checksums prove, and what do they not prove?',
    '22-complete-security-demo': 'Step 23 failed. How do you continue without starting again from step 1?',
    '23-image-upgrade': 'While the upgrade was held, going back took seconds. After it was finished, going back took minutes. What was still there the first time?',
}

DOCS = []


def doc(n, name, title, concept, summary, what, why, how, diagram, prereq, install, scripts, verify, mistakes, trouble, security,
        cleanup=None, cleanup_text=None, config=None, links=None, extra=None, grocery=None, school=None):
    DOCS.append(dict(file='%02d-%s.md' % (n, name), title=title, concept=concept, summary=summary, what=what, why=why, how=how,
                     diagram=diagram, prereq=prereq, install=install, scripts=scripts, verify=verify, mistakes=mistakes,
                     trouble=trouble, security=security, cleanup=cleanup or [], cleanup_text=cleanup_text, config=config or [],
                     links=links or [], extra_commands=extra, grocery=grocery, school=school))


from docs_content_a import register as _a  # noqa: E402
from docs_content_b import register as _b  # noqa: E402
from docs_content_c import register as _c  # noqa: E402
_a(doc)
_b(doc)
_c(doc, dia)

EXPECTED_FILES = ['01-Getting-Started.md', '02-Kubernetes-Basics.md', '03-Tool-Installation.md', '04-Configuration-Profiles.md',
                  '05-Linux-and-macOS-Guide.md', '06-Windows-Guide.md', '07-Kind-Guide.md', '08-Azure-AKS-Guide.md',
                  '09-Generic-Kubernetes-Guide.md', '10-Script-Reference.md', '11-Kubectl-Command-Reference.md',
                  '12-Helm-Command-Reference.md', '13-Docker-Guide.md', '14-Kubernetes-Networking.md', '15-Istio-Installation.md',
                  '16-Istio-Routing.md', '17-Istio-Security.md', '18-mTLS-Explained.md', '19-Keycloak-Installation.md',
                  '20-Keycloak-Realm-Configuration.md', '21-OAuth2-and-OIDC.md', '22-Single-Sign-On.md', '23-Java25-Spring-Boot.md',
                  '24-Java-Service-to-Service.md', '25-Java-mTLS.md', '26-KEDA-Autoscaling.md', '27-Prometheus-Queries.md',
                  '28-Grafana-Dashboards.md', '29-Kiali-and-Tracing.md', '30-Certificate-Management.md', '31-Backup-and-Restore.md',
                  '32-Security-Best-Practices.md', '33-Troubleshooting.md', '34-Common-Errors.md', '35-Air-Gapped-Installation.md',
                  '36-Production-Readiness.md', '37-Testing-Guide.md', '38-Cleanup-Guide.md', '39-Architecture-Diagrams.md',
                  '40-Glossary.md', '41-Compatibility-Matrix.md', '42-Azure-Cost-Considerations.md', '43-Disaster-Recovery.md',
                  '44-Operational-Runbook.md', '45-Hands-On-Labs.md', '46-Image-List-and-Upgrades.md']
