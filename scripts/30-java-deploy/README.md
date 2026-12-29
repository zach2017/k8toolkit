# 30-java-deploy - Java Deployment

Deploy, upgrade, restart, roll back and check the seven Java demonstration
applications in a cluster. Every application is installed with the same
Helm chart (helm/java-application); each deploy script adds the few values
that make the application what it is.

  deploy-java-home            public landing page (no sign-in)
  deploy-java-web-client      web application, signs users in with Keycloak
  deploy-java-api-server      grocery store API, accepts access tokens
  deploy-java-service-client  program that signs in with client credentials
  deploy-java-admin           administrator-only web application
  deploy-java-mtls-server     HTTPS server that asks for a client certificate
  deploy-java-mtls-client     HTTPS client that presents a certificate

The release name, the Deployment and the Service all carry the application
name. No password or client secret is ever passed on a command line: the
applications read them from Kubernetes Secrets that other scripts create.

Order for a first installation: PostgreSQL, Keycloak and its realm, the
client secrets, then the applications (run-complete-demo does all of it).

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `upgrade-java-application` | Change the image tag (or the number of pods) of a deployed application and keep all its other settings. | Yes | `./upgrade-java-application.sh --namespace demo --name java-api-server --tag 1.0.1 --dry-run` |
| `restart-java-application` | Restart the pods of one application one after the other (for example after a Secret changed). | Yes | `./restart-java-application.sh --namespace demo --name java-web-client --dry-run` |
| `rollback-java-application` | Return one application to an earlier Helm revision (by default the previous one). | Yes | `./rollback-java-application.sh --namespace demo --name java-api-server --dry-run` |
| `delete-java-application` | Remove one application from the cluster (its Helm release with Deployment, Service and ServiceAccount). | Yes (asks first) | `./delete-java-application.sh --namespace demo --name java-mtls-client --dry-run` |
| `get-java-application-status` | Show whether one application is deployed and healthy - release, image, pods, restarts and recent problems. | No | `./get-java-application-status.sh --namespace demo --name java-api-server` |
| `get-java-application-logs` | Show the logs of one application (all its pods), with passwords and tokens masked. | No | `./get-java-application-logs.sh --namespace demo --name java-api-server` |
| `get-java-application-errors` | Show only the error lines and stack traces in the logs of one application. | No | `./get-java-application-errors.sh --namespace demo --name java-api-server` |
| `check-java-health` | Ask one application whether it is alive and ready (Spring Boot health endpoints on the management port). | No | `./check-java-health.sh --namespace demo --name java-api-server` |
| `check-java-readiness` | Check that every pod of one application is Ready and that its Service has endpoints. | No | `./check-java-readiness.sh --namespace demo --name java-api-server` |
| `test-java-api` | Test java-api-server from inside the cluster - public greeting, refusal without a token and (optionally) calls with a real token. | No | `./test-java-api.sh --namespace demo` |
| `test-java-mtls` | Run the mutual TLS demonstrations of java-mtls-client against java-mtls-server - one call that must work and three that must be refused. | No | `./test-java-mtls.sh --namespace demo` |
| `deploy-java-home` | Deploy java-home (the public landing page) with the toolkit's Helm chart, or upgrade it to another image tag. | Yes | `./deploy-java-home.sh --namespace demo --tag 1.0.0 --profile kind --dry-run` |
| `deploy-java-web-client` | Deploy java-web-client (the web application with Keycloak sign-in) with the toolkit's Helm chart, or upgrade it to another image tag. | Yes | `./deploy-java-web-client.sh --namespace demo --tag 1.0.0 --profile kind --dry-run` |
| `deploy-java-api-server` | Deploy java-api-server (the grocery store API) with the toolkit's Helm chart, or upgrade it to another image tag. | Yes | `./deploy-java-api-server.sh --namespace demo --tag 1.0.0 --profile kind --dry-run` |
| `deploy-java-service-client` | Deploy java-service-client (the program that signs in with client credentials) with the toolkit's Helm chart, or upgrade it to another image tag. | Yes | `./deploy-java-service-client.sh --namespace demo --tag 1.0.0 --profile kind --dry-run` |
| `deploy-java-admin` | Deploy java-admin (the administrator-only web application) with the toolkit's Helm chart, or upgrade it to another image tag. | Yes | `./deploy-java-admin.sh --namespace demo --tag 1.0.0 --profile kind --dry-run` |
| `deploy-java-mtls-server` | Deploy java-mtls-server (the HTTPS server that requires a client certificate) with the toolkit's Helm chart, or upgrade it to another image tag. | Yes | `./deploy-java-mtls-server.sh --namespace demo --tag 1.0.0 --profile kind --dry-run` |
| `deploy-java-mtls-client` | Deploy java-mtls-client (the HTTPS client that presents a client certificate) with the toolkit's Helm chart, or upgrade it to another image tag. | Yes | `./deploy-java-mtls-client.sh --namespace demo --tag 1.0.0 --profile kind --dry-run` |

More: [docs/23-Java25-Spring-Boot.md](../../docs/23-Java25-Spring-Boot.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://helm.sh/docs/helm/helm_upgrade/>
- <https://kubernetes.io/docs/concepts/workloads/controllers/deployment/>
- <https://docs.spring.io/spring-boot/reference/actuator/endpoints.html>
