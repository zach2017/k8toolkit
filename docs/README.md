# Guides

Forty-six guides, written in plain language. Every guide has the same 18 parts: what, why, how, two pictures (a grocery store and a school), a diagram, prerequisites, installation, configuration, commands, what every command does, expected output, verification, common mistakes, troubleshooting, security, cleanup and official links.

| Guide | In one sentence |
|---|---|
| [Getting Started](01-Getting-Started.md) | Check your tools, choose a profile, look at your cluster and run the first demonstration. |
| [Kubernetes Basics](02-Kubernetes-Basics.md) | The few ideas you need: cluster, node, pod, Deployment, Service, namespace - and how to look at each. |
| [Tool Installation](03-Tool-Installation.md) | Which programs the toolkit needs, which versions, and how to check them without installing anything by accident. |
| [Configuration Profiles](04-Configuration-Profiles.md) | One file per environment holds your settings; the command line always wins over the file. |
| [Linux and macOS Guide](05-Linux-and-macOS-Guide.md) | How to run the `.sh` scripts: which shell, which tools, and what is different on macOS. |
| [Windows Guide](06-Windows-Guide.md) | How to run the `.bat` scripts in Command Prompt or PowerShell - without WSL or Git Bash. |
| [Kind Guide](07-Kind-Guide.md) | A small Kubernetes cluster inside Docker on your own computer - the easiest place to try everything. |
| [Azure AKS Guide](08-Azure-AKS-Guide.md) | Use the toolkit with Azure Kubernetes Service: sign in, get credentials, respect what Azure already manages, and know what costs money. |
| [Generic Kubernetes Guide](09-Generic-Kubernetes-Guide.md) | Use the toolkit with any conforming cluster - on premises, another cloud, or a lab - by telling it what your cluster offers. |
| [Script Reference](10-Script-Reference.md) | Every script of the toolkit, by category, with its purpose - and how to find the one you need. |
| [Kubectl Command Reference](11-Kubectl-Command-Reference.md) | Which `kubectl` commands the scripts run for you, and what each of them means. |
| [Helm Command Reference](12-Helm-Command-Reference.md) | Which `helm` commands the scripts run, what a chart, a release and a revision are, and how to roll back. |
| [Docker Guide](13-Docker-Guide.md) | Build, tag, inspect and push the container images of the Java applications - with pinned base images and without `latest`. |
| [Kubernetes Networking](14-Kubernetes-Networking.md) | How pods find and reach each other: Services, DNS, endpoints, network policies - and how to test a connection from the inside. |
| [Istio Installation](15-Istio-Installation.md) | Install the service mesh in three checked steps - base, control plane, gateway - and add your applications to it. |
| [Istio Routing](16-Istio-Routing.md) | Bring requests from outside to the right application: Gateway, hosts, paths, and safe ways to shift traffic. |
| [Istio Security](17-Istio-Security.md) | Let the mesh check who is calling: token checks at the sidecar and rules about who may call what. |
| [mTLS Explained](18-mTLS-Explained.md) | Both sides of a connection show a certificate. How the mesh does it for you, and how to prove that it is really on. |
| [Keycloak Installation](19-Keycloak-Installation.md) | Install the identity provider with its PostgreSQL database - with passwords that are generated, stored as Secrets and never typed. |
| [Keycloak Realm Configuration](20-Keycloak-Realm-Configuration.md) | Create the realm, roles, groups, clients and demonstration users from a chart - the same way every time. |
| [OAuth2 and OIDC](21-OAuth2-and-OIDC.md) | Tokens in plain words: who issues them, what is inside, how an API checks them, and what 401 and 403 mean. |
| [Single Sign-On](22-Single-Sign-On.md) | Sign in once, use several applications, sign out everywhere - the whole browser journey, step by step. |
| [Java 25 Spring Boot](23-Java25-Spring-Boot.md) | The seven demonstration applications: what each one shows, how to build, run, deploy and check them. |
| [Java Service-to-Service](24-Java-Service-to-Service.md) | A program without a user gets its own token (Client Credentials) and may do exactly what its service role allows. |
| [Java mTLS](25-Java-mTLS.md) | Two Java applications prove their identity to each other with their own certificates - without the mesh doing it for them. |
| [KEDA Autoscaling](26-KEDA-Autoscaling.md) | Scale on events - a queue, a schedule, a Prometheus query - down to zero and back, and watch it happen. |
| [Prometheus Queries](27-Prometheus-Queries.md) | Collect numbers from every part of the platform and ask questions about them - starting with the simplest: is it up? |
| [Grafana Dashboards](28-Grafana-Dashboards.md) | Turn the numbers into pictures: install Grafana, connect it to Prometheus and load the toolkit's dashboards. |
| [Kiali and Tracing](29-Kiali-and-Tracing.md) | See who calls whom (Kiali) and follow one request through every service it touches (tracing). |
| [Certificate Management](30-Certificate-Management.md) | Create, check, renew and rotate certificates - by hand for learning, with cert-manager for real work. |
| [Backup and Restore](31-Backup-and-Restore.md) | Save the configuration of a namespace, a release, a realm or a database - check the backup - and restore with a preview first. |
| [Security Best Practices](32-Security-Best-Practices.md) | The rules the toolkit follows, and the checks that tell you how your namespace is doing. |
| [Troubleshooting](33-Troubleshooting.md) | From "it does not work" to a cause: start broad, follow the request, and keep facts apart from guesses. |
| [Common Errors](34-Common-Errors.md) | The error messages you will meet most often, in plain words: what they mean, what may cause them, how to confirm it. |
| [Air-Gapped Installation](35-Air-Gapped-Installation.md) | Install the platform where there is no internet: list, download, seal, carry in, verify, mirror, install. |
| [Production Readiness](36-Production-Readiness.md) | What must be true before real users arrive - a checklist with the script that checks each line. |
| [Testing Guide](37-Testing-Guide.md) | How the toolkit tests itself and a platform installed with it - and how to read PASS, WARNING, FAIL and NOT RUN. |
| [Cleanup Guide](38-Cleanup-Guide.md) | Remove what a demonstration created - and only that - with a preview and a clear yes. |
| [Architecture Diagrams](39-Architecture-Diagrams.md) | Every diagram of the toolkit in one place: architecture, flows and step-by-step sequences. |
| [Glossary](40-Glossary.md) | The words of this toolkit in plain language, each with a picture from a grocery store. |
| [Compatibility Matrix](41-Compatibility-Matrix.md) | Which versions the toolkit installs and uses, and how to change one safely. |
| [Azure Cost Considerations](42-Azure-Cost-Considerations.md) | What costs money on Azure when you run the demonstration, how to see it, and how not to leave it running. |
| [Disaster Recovery](43-Disaster-Recovery.md) | What to do when a namespace, a database or a whole cluster is lost - and how to be ready before it happens. |
| [Operational Runbook](44-Operational-Runbook.md) | The routine work of running the platform: daily checks, weekly checks, and what to do for the usual requests. |
| [Hands-On Labs](45-Hands-On-Labs.md) | Twenty-three exercises, from looking at a cluster to the complete security demonstration and an upgrade without downtime - each with a goal, steps and a question. |
| [Image List and Upgrades](46-Image-List-and-Upgrades.md) | One list of the image versions in use, and one safe way to change a version: the new version starts next to the old one, is tested, gets the requests step by step - and there is always a way back. |

Also here: [prometheus/Prometheus-Queries-and-Troubleshooting.md](prometheus/Prometheus-Queries-and-Troubleshooting.md) (every query explained) and `diagrams/` (the Mermaid source of every diagram).

The guides explain the scripts. To learn the commands **behind** the scripts, typed by hand, read [the tutorial](../learn/tutorial.html) ([as Markdown](../learn/TUTORIAL.md)): one worked example, then 22 chapters, with Docker and Podman. [The quiz](../learn/quiz.html) asks 115 troubleshooting questions, shows the commands as hints, and gives a certificate from 75% right.

The guides are generated by `tools/build-docs.py` from `tools/docs_content.py` and the script registry. Change those, not the files here.
