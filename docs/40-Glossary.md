# Glossary

> The words of this toolkit in plain language, each with a picture from a grocery store.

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

Kubernetes and its friends come with many new words. This guide explains each of them in one sentence and with one picture.

## 2. Why it matters

Half of understanding a system is knowing what its words mean. With the words in place, the other guides read much more easily.

## 3. How it works

The pictures stay the same in every guide and in the help of every script: the cluster is the store, a pod is an employee at a workstation, a Service is the sign over the tills, Keycloak is the customer service desk.

## 4. Grocery store analogy

A toolkit is like the drawer of tools behind the customer service desk: each tool does one job.

## 5. School analogy

A toolkit is like the supply cupboard in a school office: each item has one use.

## 6. Architecture diagram

**Kubernetes architecture**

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

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- Nothing. This guide is for reading.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Nothing to install.
2. To see a word in action, search the scripts for it: `search-scripts` with `--text WORD`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

This topic has no settings of its own. The general settings (profile, context, namespace, timeout, output format) are explained in [04-Configuration-Profiles.md](04-Configuration-Profiles.md).

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Find scripts by words in their name or purpose | `./scripts/42-testing/search-scripts.sh --text certificate` | `scripts\42-testing\search-scripts.bat --text certificate` |
| List the scripts of the toolkit with their purpose - all of them or one category | `./scripts/42-testing/list-scripts.sh --category pods` | `scripts\42-testing\list-scripts.bat --category pods` |
| Show the help of any script without knowing its folder | `./scripts/42-testing/get-script-help.sh --name get-pods` | `scripts\42-testing\get-script-help.bat --name get-pods` |

### Words used in this toolkit

| Word | Meaning | Picture it |
|---|---|---|
| **access token** | A short-lived, signed pass that a program shows to an API. |  |
| **air gap** | A network that has no connection to the internet. |  |
| **AKS cluster** |  | AKS is like renting a fully managed store building from Microsoft: they run the manager's office (control plane), you run the departments. |
| **audience** | The field in a token that says which API the token is for. |  |
| **authorization code** | A one-time code Keycloak gives the browser after sign-in; the application swaps it for tokens. |  |
| **authorization policy** |  | An AuthorizationPolicy is like the rule sheet at a staff door: which badge may do what in this department. |
| **autoscaling rule** |  | Autoscaling is like opening more tills when the queues grow and closing them again when the store is quiet. |
| **Azure account** |  | Your Azure account is like the head-office badge that lets you into the stores your company owns. |
| **Azure container registry** |  | Azure Container Registry is like your company's private warehouse for sealed boxes (images). |
| **backup** |  | A backup is like a photocopy of the store's records kept in another building. |
| **certificate** |  | A certificate is like a staff badge printed by head office: it proves who you are, and it has an expiry date. |
| **chart** | A Helm package: templates plus default values for one application. |  |
| **client (Keycloak)** | An application that is registered in Keycloak and may ask for tokens. |  |
| **client credentials** | The way a program without a user signs in: with its own client id and secret. |  |
| **cluster part** |  | A cluster is like the whole grocery store: many departments working together under one roof. |
| **ConfigMap** |  | A ConfigMap is like the notice sheet taped next to a till: opening hours, prices of the day - settings anyone may read. |
| **container image** |  | A container image is like a sealed box with a uniform, tools and instructions for one job: open it anywhere and the employee can start working. |
| **context** | One entry in the kubeconfig: a cluster, a user and a default namespace. | A context is like the key ring for one particular store: it says which store you are talking to and who you are there. |
| **control plane part** |  | The control plane is like the store manager's office: it decides who works where and keeps the official records. |
| **CRD** | Custom resource definition: a new kind of object added to Kubernetes, for example VirtualService. |  |
| **demonstration step** |  | A demonstration is like a guided tour of the store for new employees: the same steps, in order, with someone explaining. |
| **deployment** |  | A Deployment is like the staffing plan for one counter: it says how many employees should be working and which uniform (image) they wear. |
| **dry run** | A preview. The API server checks the change but stores nothing. |  |
| **error** |  | Errors are the incident reports of the store: something went wrong and somebody wrote down what they saw. |
| **event** |  | Events are the announcements over the store loudspeaker: short notices about what just happened. |
| **exit code** | The number a script returns when it ends. 0 means success. |  |
| **gateway** | The managed entrance for traffic from outside into the mesh. |  |
| **Grafana dashboard** |  | Grafana is like the manager's dashboard on the office wall: charts drawn from the activity records. |
| **Helm chart** |  | A Helm chart is like the setup package for one kind of counter: instructions plus blanks (values) you fill in for your store. |
| **Helm release** |  | Helm is like a store setup package: one box that contains the shelves, the signs and the instructions, installed in one go. |
| **ID token** | A signed note that tells the application who signed in. |  |
| **image version** |  | A container image is like a sealed, labelled box of one product: the label says exactly which version is inside. The image list is the stock book of the store: one line per product, with the version that stands on the shelf. |
| **ingress rule** |  | An Ingress or Gateway is like the main entrance of the store with a greeter who sends each customer to the right department. |
| **issuer** | The field in a token that says who issued it: the address of the realm. |  |
| **Istio component** |  | Istio is like the internal traffic and security system of the store: it guides every trolley and checks every badge between departments. |
| **Istio gateway** |  | The Istio gateway is like the main entrance with a security desk: every visitor comes in here and is sent to the right department. |
| **Java application** |  | The Java applications are like the store's own software for the tills and the stock list: small programs that each do one job. |
| **JWKS** | The list of public keys that verify token signatures. |  |
| **JWT** | JSON Web Token: a signed token with three parts separated by dots. |  |
| **KEDA component** |  | KEDA is like the supervisor who calls extra cashiers when the queue gets long and sends them home when it is quiet - even down to zero. |
| **Key Vault** |  | Azure Key Vault is like a bank deposit box outside the store: keys are kept there and only lent out when needed. |
| **Keycloak client** |  | A Keycloak client is like a department that has registered with the identification office so it may ask 'who is this person?'. |
| **Keycloak realm** |  | A realm is like the staff register of one store chain: its own employees, its own roles, its own rules. |
| **Keycloak server** |  | Keycloak is like the employee identification office: it checks who you are once and hands out the badges every department trusts. |
| **Keycloak user** |  | A Keycloak user is like one entry in the staff register: a name, a way to prove identity, and the roles that person holds. |
| **Kiali view** |  | Kiali is like a live floor plan of the store that shows which departments are talking to each other. |
| **Kind cluster** |  | Kind is like a practice store built inside a warehouse: small, cheap and safe to experiment in. |
| **kubeconfig** | The file that tells kubectl which clusters exist and how to sign in. |  |
| **log** |  | Logs are the notebook an employee keeps during the shift: every line says what happened and when. |
| **mesh** | All pods that have an Istio sidecar and follow the same rules. |  |
| **mTLS** | Mutual TLS: both sides of a connection show a certificate. |  |
| **mTLS setting** |  | mTLS is like two employees who both show their staff badges before they hand anything over, and then speak in a code nobody else understands. |
| **namespace** |  | A namespace is like one department of the store (bakery, dairy): the same building, but its own shelves and its own staff list. |
| **network path** |  | Networking is like the aisles, doors and phone lines of the store: the paths people and messages travel. |
| **network policy** |  | A NetworkPolicy is like a staff-only sign on a door: it says who may walk through and who may not. |
| **node** |  | A node is like one work area of the store with its own counters and power outlets; employees (pods) are placed on it. |
| **offline artifact** |  | An air-gapped cluster is like a store on an island with no delivery road: everything it needs must be packed on a boat in advance. |
| **optional component** |  | Optional components are like extra counters a store may add (a coffee bar, a pharmacy): useful, but the store runs without them. |
| **permission rule** |  | RBAC is like the job descriptions of the store: a cashier may open the till, only the manager may open the safe. |
| **PKCE** | Proof Key for Code Exchange: a secret made up for one sign-in, so that a stolen code is useless. |  |
| **pod** |  | A pod is like one employee at a workstation: the place where the work actually happens. |
| **PostgreSQL database** |  | PostgreSQL is like the store's permanent ledger: sales and stock records that must never be lost. |
| **problem** |  | Troubleshooting is like a store detective's work: collect the evidence first, then explain what happened, and only then decide what to fix. |
| **profile** | A file with settings for one environment, for example config/kind.env. |  |
| **Prometheus metric** |  | Prometheus is like the store's activity records: every few seconds it writes down numbers such as queue length and sales per till. |
| **realm** | One closed world in Keycloak with its own users, roles and clients. |  |
| **refresh token** | A token that gets new access tokens without asking the user again. |  |
| **registry** |  | A registry is like the central warehouse where the sealed boxes (images) are kept until a store orders them. |
| **release** | One installation of a Helm chart, with a name and a history. |  |
| **report** |  | A report is like the end-of-day summary for the manager: the important numbers on one page. |
| **required tool** |  | Before a grocery store can open, the lights, the tills and the scales must work. Prerequisites are the tools this toolkit needs before it can do anything. |
| **routing rule** |  | Routing rules are like the signs above the aisles: they decide which department a customer is sent to. |
| **ScaledObject** | The KEDA object that says what to scale, on which signal, between which limits. |  |
| **script** |  | The script index is like the store directory at the entrance: it tells you which aisle has what. |
| **Secret** |  | A Secret is like the safe in the back office: it holds keys and codes. In Kubernetes the contents are only encoded (base64), not encrypted, so treat access to it like access to the safe. |
| **security setting** |  | Security checks are like the evening walk-through of the store: are the doors locked, is the safe closed, is anyone where they should not be? |
| **service** |  | A Service is like the phone number of a department: you call one number and whoever is on duty answers. |
| **setting** |  | A configuration profile is like the opening-day checklist for one particular store: which doors, which tills, which opening hours. |
| **sidecar** | The helper container (Envoy proxy) that Istio adds to a pod. |  |
| **sidecar proxy** |  | A sidecar is like a personal assistant standing next to each employee: every message goes through the assistant, who checks badges and keeps notes. |
| **sign-on flow** |  | Single sign-on is like showing your badge once at the staff entrance and then walking into every department without being asked again. |
| **SPIFFE identity** | The name in a mesh certificate: spiffe://cluster.local/ns/NAMESPACE/sa/SERVICEACCOUNT. |  |
| **test** |  | Tests are like the opening checklist: try every till and every door before customers arrive. |
| **token rule** |  | A JWT is like a temporary access badge with your name, your roles and an expiry time printed on it, stamped so it cannot be forged. |
| **tool** |  | A toolkit is like the drawer of tools behind the customer service desk: each tool does one job. |
| **trace** |  | Tracing is like following one customer's receipt through the store: entrance, bakery, till - with the time spent at each stop. |
| **VirtualService** | The Istio object that says which host and path go to which Service. |  |
| **volume** |  | Persistent storage is like the stock room: what is put there is still there tomorrow, even when the staff changes. |
| **workload** |  | Workloads are the different kinds of staffing plans in the store: permanent counters, one-off tasks and scheduled chores. |

## 11. Explanation of every command

### `search-scripts`

Find scripts by words in their name or purpose.

Tests are like the opening checklist: try every till and every door before customers arrive. This script looks through the tests for the text you give it.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/42-testing/search-scripts.sh --text "client secret"`

### `list-scripts`

List the scripts of the toolkit with their purpose - all of them or one category.

The index at the back of a cookbook: every recipe with one line about what it makes, grouped by chapter.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/42-testing/list-scripts.sh --category 24`

### `get-script-help`

Show the help of any script without knowing its folder.

Tests are like the opening checklist: try every till and every door before customers arrive. This script reads the current tests and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/42-testing/get-script-help.sh --name install-keycloak --examples`

## 12. Expected output

| Script | What you should see |
|---|---|
| `search-scripts` | The requested information on standard output. Progress and hints go to standard error. |
| `list-scripts` | The requested information on standard output. Progress and hints go to standard error. |
| `get-script-help` | The requested information on standard output. Progress and hints go to standard error. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/42-testing/list-scripts.sh --category pods` - List the scripts of the toolkit with their purpose - all of them or one category.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Using "container", "pod" and "Deployment" as the same thing. | A container is one program in a box; a pod is one or more containers that live together; a Deployment keeps pods running. |
| Mixing up authentication and authorization. | Authentication: who are you? Authorization: what may you do? |
| Mixing up TLS and mTLS. | TLS: the server shows a certificate. mTLS: both sides do. |
| Mixing up ID token and access token. | The ID token is for the application (who signed in). The access token is for the API (what the caller may do). |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| A word is missing here. | `search-scripts` |
| You want the official definition. | See the official links at the end of this guide. |
| You want to see the thing in your cluster. | `get-cluster-inventory` |
| You want an example. | `list-scripts` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Words matter in security: "encrypted" and "encoded" are not the same. Base64 is an encoding.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Nothing to clean up.

## 18. Official links

- <https://www.keycloak.org/docs/latest/server_admin/#core-concepts-and-terms>
- <https://istio.io/latest/docs/reference/glossary/>
- <https://kubernetes.io/docs/reference/glossary/>
- <https://www.shellcheck.net/wiki/Home>
- <https://bats-core.readthedocs.io/en/stable/>
- <https://pester.dev/docs/quick-start>
- <https://helm.sh/docs/helm/helm_lint/>
- <https://playwright.dev/docs/intro>

---

Next: [Compatibility Matrix](41-Compatibility-Matrix.md) - Back to the [list of guides](README.md).
