#!/usr/bin/env python3
"""build-examples.py - write the 22 example folders from one description.

Every example has five steps (check prerequisites, setup, verify, test,
cleanup). A step is a list of toolkit scripts with their arguments; it is
stored once in NN-name.steps and run by examples/_lib/run-example.sh (Linux,
macOS) or examples/_lib/Invoke-Example.ps1 (Windows). The .sh and .bat files
only start those runners, so an example never repeats what a script does.

The tool refuses to write an example that names a script or an option that
does not exist (checked against SCRIPT-INDEX.json).

Usage: python3 tools/build-examples.py [--check]
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STEP_FILES = [('01-check-prerequisites', 'check', 'Check what the example needs'),
              ('02-setup', 'setup', 'Set up'),
              ('03-verify', 'verify', 'Verify'),
              ('04-test', 'test', 'Test'),
              ('05-cleanup', 'cleanup', 'Clean up')]
COMMON = {'help', 'version', 'examples', 'explain', 'profile', 'verbose', 'debug', 'no-color', 'non-interactive'}

EXAMPLES = [
    dict(id='01-cluster-health', title='Cluster health',
         learn='How to look at a cluster before you touch it: who you are connected to, whether the control plane answers, what is failing right now.',
         grocery='Before the store opens, the manager walks through it: are the lights on, do the tills work, is a freezer beeping? Nothing is moved - the manager only looks.',
         school='The head teacher walks the corridors before the first bell: every classroom has a teacher, the heating works, no alarm is ringing.',
         needs=['kubectl', 'a kubeconfig that can reach a cluster'], doc='02-Kubernetes-Basics.md', local=False,
         check=['check-prerequisites', 'check-kubeconfig', 'check-cluster-access'],
         setup=['get-cluster-info', 'get-cluster-version'],
         verify=['get-cluster-health', 'get-control-plane-status', 'check-core-dns'],
         test=['get-cluster-errors', 'get-cluster-warnings', 'get-cluster-capacity'],
         cleanup=['get-deployment-inventory'], confirm=False,
         expect='Every step prints a report. Nothing in the cluster is created or changed; "cleanup" only shows that the example left nothing behind.',
         trouble=['diagnose-cluster', 'check-cluster-connectivity', 'check-cluster-permissions']),
    dict(id='02-simple-deployment', title='A first Deployment and Service',
         learn='How a Deployment keeps pods running, how a Service gives them one stable address, and how scaling and restarting work.',
         grocery='You open a new till: the store manager (Deployment) makes sure the right number of cashiers (pods) are at work, and the sign "Tills" (Service) points customers to whichever cashier is free.',
         school='A class needs a teacher in the room at all times. The school office (Deployment) sends a substitute when one is ill; the room number on the door (Service) never changes.',
         needs=['kubectl', 'Docker', 'a local cluster (Kind or Docker Desktop)'], doc='02-Kubernetes-Basics.md', local=True,
         check=['check-prerequisites', 'check-docker', 'check-cluster-access'],
         setup=['build-java-docker-image --name java-home --tag 1.0.0', '? load-java-image-kind --name java-home --tag 1.0.0',
                'create-namespace {NS}',
                'create-deployment {NS} --name hello-web --image java-home --tag 1.0.0 --port 8080 --readiness-path /actuator/health/readiness --liveness-path /actuator/health/liveness --probe-port 8081 --wait',
                'create-clusterip-service {NS} --name hello-web --port 80 --target-port 8080'],
         verify=['get-deployment-status {NS} --name hello-web', 'check-deployment-readiness {NS} --name hello-web', 'get-service-endpoints {NS} --service hello-web'],
         test=['scale-deployment {NS} --name hello-web --replicas 2 --wait', 'get-deployment-replicas {NS} --name hello-web',
               'restart-deployment {NS} --name hello-web --wait', 'get-deployment-history {NS} --name hello-web'],
         cleanup=['delete-service {NS} --service hello-web', 'delete-deployment {NS} --name hello-web'], confirm=True,
         expect='A Deployment "hello-web" with ready pods and a Service of the same name. The test scales it to two pods and restarts it without downtime.',
         trouble=['diagnose-deployment', 'diagnose-pod', 'diagnose-image-pull']),
    dict(id='03-service-networking', title='Services, DNS and network policies',
         learn='How pods find each other by name, how to test a connection from inside the cluster, and how a network policy closes doors.',
         grocery='Departments call each other by their internal extension, not by the name of the person on shift. A locked staff door (network policy) only opens for the departments on its list.',
         school='Pupils find a room by its number, whoever teaches there today. Some rooms - the chemistry store - only open for certain teachers.',
         needs=['kubectl', 'the Deployment of example 02 (or any Service named hello-web)'], doc='14-Kubernetes-Networking.md', local=True,
         check=['check-prerequisites', 'check-cluster-access', 'check-core-dns'],
         setup=['deploy-curl-test-pod {NS}', 'create-network-policy {NS} --name allow-same-namespace --type allow-same-namespace'],
         verify=['get-services {NS}', 'get-service-dns {NS} --service hello-web', 'get-network-policies {NS}'],
         test=['check-dns-resolution {NS} --service hello-web', 'check-service-connectivity {NS} --service hello-web --port 80', 'check-network-policy {NS}'],
         cleanup=['delete-network-policy {NS} --name allow-same-namespace', 'cleanup-test-pods {NS}'], confirm=True,
         expect='The test pod resolves "hello-web" and gets an answer from it. The network policy is listed and selects existing pods.',
         trouble=['diagnose-dns', 'diagnose-service', 'diagnose-network']),
    dict(id='04-java-application', title='A Java 25 Spring Boot application with Helm',
         learn='How the toolkit builds a container image, installs it with the Helm chart, and checks health, readiness and logs.',
         grocery='A new department arrives as a ready-made kit (the chart): shelves, signs and opening hours are all in the box. You only say which goods (the image) go on the shelves.',
         school='A new class starts from the school template: timetable, room, register. Only the names on the register are different.',
         needs=['kubectl', 'helm', 'Docker'], doc='23-Java25-Spring-Boot.md', local=False,
         check=['check-prerequisites --for java', 'check-docker', 'check-cluster-access'],
         setup=['run-basic-demo {NS}'],
         verify=['get-java-application-status {NS} --name java-home', 'check-java-readiness {NS} --name java-home', 'check-java-health {NS} --name java-home'],
         test=['get-java-application-logs {NS} --name java-home', 'get-java-application-errors {NS} --name java-home'],
         cleanup=['cleanup-demo {NS} --demo basic'], confirm=True,
         expect='The Helm release "java-home" is deployed, its pod is ready, health is UP and the log shows no errors.',
         trouble=['diagnose-java-startup', 'diagnose-helm', 'diagnose-image-pull']),
    dict(id='05-istio-installation', title='Install Istio',
         learn='How to install the service mesh in three parts - base, control plane, ingress gateway - and how to check each part.',
         grocery='The store hires a security and logistics team (Istio): a head office (istiod), a guard for every department (sidecars) and one staffed front entrance (the gateway).',
         school='The school gets hall monitors: an office that plans them (istiod), one monitor per classroom door (sidecar) and a reception desk at the main entrance (gateway).',
         needs=['kubectl', 'helm', 'cluster administrator rights'], doc='15-Istio-Installation.md', local=False,
         check=['check-prerequisites --for istio', 'check-istio-prerequisites', 'detect-istio-installation'],
         setup=['install-istio-base', 'install-istiod', 'install-istio-gateway'],
         verify=['verify-istio-base', 'verify-istiod', 'verify-istio-gateway'],
         test=['get-istio-status', 'get-ingress-gateway-status', 'analyze-istio {NS}'],
         cleanup=['uninstall-istio-gateway', 'uninstall-istiod', 'uninstall-istio-base'], confirm=True,
         expect='Three Helm releases (istio-base, istiod, istio-ingressgateway) are deployed and their pods are ready.',
         trouble=['diagnose-istio', 'diagnose-istio-gateway', 'get-istio-errors']),
    dict(id='06-istio-routing', title='Route traffic through the Istio gateway',
         learn='How a request from outside reaches the right application: Gateway, host names, paths and routes.',
         grocery='At the entrance a greeter reads your shopping list and sends you to the right aisle: bread to the bakery, "/api" to the service desk.',
         school='The receptionist reads the visitor slip and sends the visitor to the right room; nobody wanders the corridors.',
         needs=['Istio (example 05)', 'the application of example 04'], doc='16-Istio-Routing.md', local=False,
         check=['check-prerequisites --for istio', 'verify-istio-gateway', 'check-cluster-access'],
         setup=['enable-sidecar-injection {NS}', 'install-gateway-config', 'install-istio-routing {NS}'],
         verify=['get-istio-gateways', 'get-virtual-services {NS}', 'check-gateway-routes', 'check-route-conflicts'],
         test=['check-gateway-listeners', 'check-gateway-backends {NS}', 'analyze-istio {NS}'],
         cleanup=['uninstall-istio-routing {NS}', 'uninstall-gateway-config'], confirm=True,
         expect='One Gateway and the VirtualServices of the demonstration exist; every route points at an existing Service, and no two routes claim the same host and path.',
         trouble=['diagnose-ingress-gateway', 'diagnose-404', 'diagnose-503']),
    dict(id='07-istio-mtls', title='Mutual TLS in the mesh',
         learn='How sidecars prove who they are to each other, how to switch from PERMISSIVE to STRICT safely, and how to prove that plain text is refused.',
         grocery='Staff show their badge to each other at every stockroom door - both sides. A visitor without a badge does not get in, however polite.',
         school='Teachers handing over an exam paper both show their staff card. A stranger in the corridor cannot collect the papers.',
         needs=['Istio (example 05)', 'an application with sidecars in the namespace (example 06)'], doc='18-mTLS-Explained.md', local=False,
         check=['check-prerequisites --for istio', 'verify-istiod', 'check-sidecar-injection {NS}'],
         setup=['enable-mtls-permissive {NS}', 'deploy-mesh-test-pod {NS}', 'deploy-nonmesh-test-pod', 'enable-mtls-strict {NS}'],
         verify=['get-mtls-status {NS}', 'get-peer-authentication {NS}', 'verify-mtls {NS}'],
         test=['test-mtls-success {NS} --service java-home --path /', 'test-mtls-rejection {NS} --service java-home --path /'],
         cleanup=['enable-mtls-permissive {NS}', 'cleanup-test-pods {NS}'], confirm=True,
         expect='A call from a pod with a sidecar succeeds; the same call from a pod outside the mesh is refused. An HTTP 200 alone would prove nothing - the pair of results does.',
         trouble=['diagnose-mtls', 'diagnose-sidecar', 'get-proxy-certificates']),
    dict(id='08-postgresql', title='PostgreSQL for Keycloak',
         learn='How to install a database whose password you never type on a command line, how to check it, and how to back it up.',
         grocery='The store gets a safe for its ledgers. The combination is set once, kept in a sealed envelope (a Secret), and nobody shouts it across the shop.',
         school='The school archive: one locked room, a register of who may enter, and a copy of the important files kept elsewhere.',
         needs=['kubectl', 'helm', 'a default StorageClass'], doc='19-Keycloak-Installation.md', local=False,
         check=['check-prerequisites', 'check-cluster-access', 'get-cluster-storage-info'],
         setup=['create-postgresql-secret', 'install-postgresql'],
         verify=['get-postgresql-status', 'check-postgresql-readiness', 'get-postgresql-storage'],
         test=['check-postgresql-connectivity', 'list-postgresql-databases', 'get-postgresql-connections'],
         cleanup=['uninstall-postgresql'], confirm=True,
         expect='A StatefulSet "postgresql" with a bound volume; the database answers and lists the keycloak database.',
         trouble=['diagnose-postgresql', 'diagnose-pvc', 'get-postgresql-errors']),
    dict(id='09-keycloak', title='Install Keycloak',
         learn='How to install the identity provider on top of PostgreSQL and check its health, host name and discovery document.',
         grocery='The customer service desk where membership cards are issued: one desk for the whole store, so no department keeps its own list of customers.',
         school='The school office issues every pupil card. Teachers check the card; they do not keep their own lists of who belongs to the school.',
         needs=['PostgreSQL (example 08)', 'helm'], doc='19-Keycloak-Installation.md', local=False,
         check=['check-prerequisites', 'check-keycloak-prerequisites', 'check-postgresql-readiness'],
         setup=['create-keycloak-admin-secret', 'install-keycloak'],
         verify=['get-keycloak-status', 'get-keycloak-health', 'check-keycloak-database'],
         test=['check-keycloak-hostname', 'check-keycloak-admin-access', 'get-keycloak-version'],
         cleanup=['uninstall-keycloak'], confirm=True,
         expect='Keycloak is ready, connected to PostgreSQL, and answers on its internal address. The administrator password exists only in a Secret.',
         trouble=['diagnose-keycloak', 'get-keycloak-errors', 'check-keycloak-https']),
    dict(id='10-keycloak-realm', title='The demonstration realm',
         learn='How realm, roles, groups, clients and users are created from a chart - repeatable, without resetting passwords or client secrets on every run.',
         grocery='The membership rule book: which cards exist (roles), which clubs (groups), which tills accept cards (clients) - written down once and applied the same way every time.',
         school='The school rules: year groups, prefects, which doors open with which card. Written in one book, not remembered by each teacher.',
         needs=['Keycloak (example 09)'], doc='20-Keycloak-Realm-Configuration.md', local=False,
         check=['check-prerequisites', 'get-keycloak-readiness', 'check-keycloak-admin-access'],
         setup=['create-keycloak-demo-users-secret', 'validate-keycloak-realm', 'install-keycloak-realm'],
         verify=['list-keycloak-realms', 'describe-keycloak-realm --realm demorealm', 'list-keycloak-roles --realm demorealm', 'list-keycloak-groups --realm demorealm'],
         test=['list-keycloak-clients --realm demorealm', 'list-keycloak-users --realm demorealm', 'check-keycloak-discovery --realm demorealm', 'check-keycloak-jwks --realm demorealm'],
         cleanup=['uninstall-keycloak-realm'], confirm=True,
         expect='Realm "demorealm" with the roles admin, developer, user, viewer, service-reader and service-writer, four groups, four clients and four demonstration users.',
         trouble=['diagnose-keycloak', 'get-keycloak-events', 'diagnose-oidc']),
    dict(id='11-java-oidc', title='A Java API that checks tokens',
         learn='How a Spring Boot resource server validates a JWT - signature, issuer, audience, expiry - and answers 401 or 403 instead of redirecting.',
         grocery='The pharmacy counter checks every prescription: is it signed by a real doctor (signature), written for this pharmacy (audience), and still valid (expiry)?',
         school='The exam room: the invigilator checks every pass - issued by this school, for this exam, for today. No pass: you stay outside (401). Wrong exam: you may not sit it (403).',
         needs=['the realm (example 10)', 'Docker'], doc='21-OAuth2-and-OIDC.md', local=False,
         check=['check-prerequisites --for java', 'check-keycloak-discovery --realm demorealm', 'check-cluster-access'],
         setup=['build-java-docker-image --name java-api-server --tag 1.0.0', '? load-java-image-kind --name java-api-server --tag 1.0.0',
                '? push-java-docker-image --name java-api-server --tag 1.0.0', 'configure-oidc-resource-server {NS}', 'deploy-java-api-server {NS} --tag 1.0.0', 'deploy-curl-test-pod {NS}'],
         verify=['check-java-readiness {NS} --name java-api-server', 'check-oidc-issuer {NS}', 'check-jwks {NS}'],
         test=['test-java-api {NS}', 'test-api-authentication {NS}', 'check-oidc-audience {NS}'],
         cleanup=['delete-java-application {NS} --name java-api-server', 'cleanup-test-pods {NS}'], confirm=True,
         expect='/api/hello answers without a token; /api/profile answers 401 without one, and 401 again for a forged, an expired and a wrong-audience token.',
         trouble=['diagnose-jwt', 'diagnose-401', 'diagnose-oidc']),
    dict(id='12-single-sign-on', title='Single sign-on for the browser applications',
         learn='The whole browser journey: public home page, redirect to Keycloak, sign-in with PKCE, a second application without a second password, logout everywhere.',
         grocery='You show your membership card once at the entrance desk and get a wristband. Every department accepts the wristband; when you leave, it is cut off - for all departments at once.',
         school='You sign in at reception in the morning and get a visitor badge. Every classroom accepts the badge; handing it back at reception ends the visit everywhere.',
         needs=['Istio with routing (examples 05 and 06)', 'the realm (example 10)', 'Docker'], doc='22-Single-Sign-On.md', local=False,
         check=['check-prerequisites --for java', 'check-keycloak-discovery --realm demorealm', 'verify-istio-gateway'],
         setup=['run-sso-demo {NS}'],
         verify=['check-oidc-discovery', 'check-oidc-redirect {NS}', 'test-public-home {NS}', 'test-protected-page {NS}'],
         test=['test-oidc-login {NS}', 'test-sso-login {NS}', 'test-sso-logout {NS}', 'test-session-expiration {NS}'],
         cleanup=['cleanup-demo {NS} --demo sso'], confirm=True,
         expect='The home page is public; a protected page sends a browser to Keycloak; one sign-in opens both applications; logout ends the session in Keycloak and in both applications.',
         trouble=['diagnose-sso', 'diagnose-oidc', 'check-oidc-redirect']),
    dict(id='13-role-based-access', title='Roles decide what you may do',
         learn='How roles from Keycloak become permissions in the API, and how to prove the whole role table - not just one happy case.',
         grocery='Every employee has a badge, but only pharmacists open the medicine cabinet and only managers open the safe. The till tests every badge against every door.',
         school='Pupils, teachers and the caretaker all have a card. The test tries every card on every door and compares the result with the door plan.',
         needs=['single sign-on (example 12)'], doc='21-OAuth2-and-OIDC.md', local=False,
         check=['check-prerequisites', 'check-java-readiness {NS} --name java-api-server', 'check-keycloak-discovery --realm demorealm'],
         setup=['deploy-curl-test-pod {NS}', 'list-keycloak-roles --realm demorealm', 'list-keycloak-users --realm demorealm'],
         verify=['get-keycloak-user --realm demorealm --username viewer', 'get-keycloak-user --realm demorealm --username admin'],
         test=['test-api-authorization {NS}', 'test-role-access {NS}'],
         cleanup=['cleanup-test-pods {NS}'], confirm=True,
         expect='viewer may read products but not inventory; user may read both; developer may also create and update; only admin may delete and read the admin status.',
         trouble=['diagnose-403', 'diagnose-jwt', 'describe-keycloak-client']),
    dict(id='14-service-to-service', title='A program signs in (Client Credentials)',
         learn='How a service without a user gets its own token from Keycloak, calls the API with it, and is limited to exactly what its service roles allow.',
         grocery='The delivery driver has no customer card. The driver has a supplier pass: it opens the loading bay and nothing else.',
         school='The catering company has its own pass for the kitchen door. It does not open classrooms.',
         needs=['the API of example 11', 'the realm (example 10)'], doc='24-Java-Service-to-Service.md', local=False,
         check=['check-prerequisites --for java', 'check-java-readiness {NS} --name java-api-server', 'check-keycloak-discovery --realm demorealm'],
         setup=['create-keycloak-client-secret --client java-service-client {NS:app-namespace}', 'build-java-docker-image --name java-service-client --tag 1.0.0',
                '? load-java-image-kind --name java-service-client --tag 1.0.0', '? push-java-docker-image --name java-service-client --tag 1.0.0',
                'deploy-java-service-client {NS} --tag 1.0.0', 'deploy-curl-test-pod {NS}'],
         verify=['check-java-readiness {NS} --name java-service-client', 'describe-keycloak-client --realm demorealm --client java-service-client'],
         test=['test-client-credentials {NS}', 'test-service-account-access {NS}'],
         cleanup=['delete-java-application {NS} --name java-service-client', 'cleanup-test-pods {NS}'], confirm=True,
         expect='The service gets a token with the role service-reader, reads products through the API, and is refused (403) when it tries to write.',
         trouble=['diagnose-jwt', 'diagnose-403', 'diagnose-oidc']),
    dict(id='15-java-mtls', title='Mutual TLS between two Java applications',
         learn='How two Spring Boot applications prove their identity to each other with their own certificates - and how wrong certificates are refused.',
         grocery='Two branch managers exchange the cash box. Each checks the other\'s company ID against the head-office list before letting go of the box.',
         school='Two schools exchange exam papers by courier. Each side checks the courier\'s ID and the seal of the other school.',
         needs=['kubectl', 'helm', 'Docker', 'openssl'], doc='25-Java-mTLS.md', local=False,
         check=['check-prerequisites --for java', 'check-openssl', 'check-cluster-access'],
         setup=['run-mtls-demo {NS}'],
         verify=['check-java-readiness {NS} --name java-mtls-server', 'check-java-readiness {NS} --name java-mtls-client', 'verify-certificate-expiration --cert-file ./certificates/java-mtls/server-fullchain.crt'],
         test=['test-java-mtls {NS}'],
         cleanup=['cleanup-demo {NS} --demo mtls'], confirm=True,
         expect='The trusted client is accepted and named by the server; a call without a client certificate, with an untrusted server and with a wrong host name each fail in the expected way.',
         trouble=['diagnose-mtls', 'diagnose-certificate', 'validate-certificate-chain']),
    dict(id='16-keda-autoscaling', title='Event-driven autoscaling with KEDA',
         learn='How KEDA scales a Deployment from a signal (CPU, a queue, a Prometheus query), down to zero and back, and how to watch it happen.',
         grocery='When the queue at the tills grows, the manager opens more tills; when the store is empty, all but one close. KEDA is the manager watching the queue.',
         school='When more pupils sign up for a club, another room and teacher are added. When nobody comes in the holidays, the club pauses.',
         needs=['kubectl', 'helm', 'optional: the API of example 11 (adds a second scaling rule)'], doc='26-KEDA-Autoscaling.md', local=False,
         check=['check-prerequisites', 'check-keda-prerequisites', 'detect-keda-installation'],
         setup=['run-keda-demo {NS}'],
         verify=['get-keda-status', 'get-rabbitmq-status', 'get-scaled-objects {NS}', 'check-keda-scaler {NS} --name queue-worker'],
         test=['check-scaling-target {NS} --deployment queue-worker', 'get-autoscaling-events {NS}', '? check-keda-scaler {NS} --name java-api-server', '? check-keda-metrics'],
         cleanup=['cleanup-load-tests {NS}', 'cleanup-demo {NS} --demo keda', 'uninstall-rabbitmq'], confirm=True,
         expect='KEDA is installed, a small RabbitMQ and the demonstration worker run, and the ScaledObject queue-worker is Ready with 0 to 5 pods. With an empty queue the worker has no pod at all. Messages are never sent by the example: put them into the queue yourself with generate-queue-messages and watch with watch-keda-scaling.',
         trouble=['diagnose-keda', 'diagnose-hpa', 'get-keda-errors']),
    dict(id='17-prometheus-monitoring', title='Monitoring with Prometheus and Grafana',
         learn='How metrics are collected from the applications, how to ask Prometheus a question, and how dashboards are loaded.',
         grocery='The store counts customers at the door, items per till and the temperature of every freezer - and draws them on a board in the office.',
         school='Attendance, marks and room temperatures are written down every hour, so that a problem shows up as a line going the wrong way.',
         needs=['kubectl', 'helm', 'an application with metrics (example 04 or 11)'], doc='27-Prometheus-Queries.md', local=False,
         check=['check-prerequisites', 'check-cluster-access', 'get-cluster-capacity'],
         setup=['run-monitoring-demo {NS}'],
         verify=['get-prometheus-status', 'check-prometheus-targets', 'get-grafana-status', 'check-service-monitors {NS}'],
         test=['query-prometheus --query up', 'check-java-metrics {NS}', 'list-grafana-dashboards'],
         cleanup=['cleanup-demo {NS} --demo monitoring'], confirm=True,
         expect='Prometheus scrapes the applications, the query "up" returns their targets, and the toolkit\'s dashboards are listed in Grafana.',
         trouble=['diagnose-prometheus', 'check-prometheus-scraping', 'get-prometheus-targets']),
    dict(id='18-troubleshooting', title='Find out what is wrong',
         learn='How to go from "it does not work" to a cause: the error catalog, the diagnose scripts, and a support bundle without secrets.',
         grocery='A freezer is warm. You do not replace the store: you check the plug, the door, the thermostat - in that order - and write down what you saw.',
         school='A pupil is missing from class. You check the register, the sick list and the corridor before you call home.',
         needs=['kubectl', 'any namespace with workloads'], doc='33-Troubleshooting.md', local=False,
         check=['check-prerequisites', 'check-cluster-access'],
         setup=['get-namespace-status {NS}', 'get-namespace-errors {NS}'],
         verify=['diagnose-namespace {NS}', 'diagnose-dns {NS}', 'get-cluster-errors'],
         test=['get-namespace-events {NS}', 'collect-support-bundle {NS}'],
         cleanup=['get-deployment-inventory'], confirm=False,
         expect='Each diagnosis lists what it confirmed, what are only possible causes, and which script to run next. The support bundle contains no Secret values.',
         trouble=['diagnose-pod', 'diagnose-deployment', 'diagnose-service']),
    dict(id='19-backup-restore', title='Backup and restore',
         learn='How to save the configuration of a namespace without its secrets, check the backup, and restore from it.',
         grocery='Every evening the day\'s ledgers are copied and the copy leaves the building. The keys to the safe are NOT in that copy.',
         school='The register is photocopied every week. The copy proves who was in which class; the exam answers stay in the locked cupboard.',
         needs=['kubectl', 'a namespace with workloads'], doc='31-Backup-and-Restore.md', local=False,
         check=['check-prerequisites', 'check-cluster-access', 'get-namespace-resources {NS}'],
         setup=['backup-namespace {NS} --output-dir ./backups/example-19'],
         verify=['validate-backup --backup-dir {LATEST:./backups/example-19}'],
         test=['restore-namespace {NS} --backup-dir {LATEST:./backups/example-19} --if-exists skip --dry-run', 'verify-restore {NS} --backup-dir {LATEST:./backups/example-19}'],
         cleanup=['get-deployment-inventory'], confirm=False,
         expect='A backup folder with manifests and checksums, without Secret values. The restore is only previewed here (--dry-run); the README shows the real restore.',
         trouble=['validate-backup', 'diagnose-namespace', 'verify-restore']),
    dict(id='20-azure-aks', title='The same platform on Azure AKS',
         learn='How to sign in, get credentials, check what AKS already manages (Istio, KEDA), and use Azure Container Registry - without creating paid resources.',
         grocery='A branch in a shopping centre: the centre provides the building, guards and electricity (managed services). You check what is already there before you bring your own.',
         school='A school that rents its building: heating and caretaker come with the rent. You do not install a second heating system by accident.',
         needs=['Azure CLI (az)', 'kubelogin', 'an existing AKS cluster and resource group'], doc='08-Azure-AKS-Guide.md', local=False,
         check=['check-prerequisites --for aks', 'check-azure-login', 'get-azure-account'],
         setup=['list-aks-clusters', 'get-aks-cluster-info', 'get-aks-credentials'],
         verify=['check-aks-connectivity', 'get-aks-node-pools', 'get-aks-istio-status', 'get-aks-keda-status'],
         test=['get-aks-network-profile', 'check-aks-acr-integration', 'get-aks-storage-classes'],
         cleanup=['get-deployment-inventory'], confirm=False,
         expect='You see the cluster, its node pools and add-ons. Nothing in Azure is created, changed or deleted by this example; get-aks-credentials writes one context into your kubeconfig.',
         trouble=['diagnose-aks', 'check-aks-private-cluster', 'get-aks-diagnostics']),
    dict(id='21-airgap', title='Prepare an air-gapped installation',
         learn='How to list, download, checksum and verify everything an installation needs, so that it can be carried into a network without internet access.',
         grocery='Stocking a store on an island: you write the list on the mainland, pack every box, seal it, and check every seal on arrival before a single box is opened.',
         school='A school trip to a hut without shops: everything is packed from a list at home, and the list is ticked off again on arrival.',
         needs=['helm', 'Docker (for images)', 'internet access for the download half'], doc='35-Air-Gapped-Installation.md', local=False,
         check=['check-prerequisites', 'list-required-tools'],
         setup=['list-required-charts', 'list-required-images', 'generate-offline-bundle --output-dir ./offline-bundle'],
         verify=['validate-offline-bundle --bundle-dir ./offline-bundle'],
         test=['check-internal-repositories', 'check-internal-registry', 'install-offline-components --bundle-dir ./offline-bundle'],
         cleanup=['get-deployment-inventory'], confirm=False,
         expect='A folder ./offline-bundle with charts, image archives and checksums that validates. The last three checks tell you which internal settings are still missing.',
         trouble=['validate-offline-bundle', 'check-internal-registry', 'check-internal-repositories']),
    dict(id='22-complete-security-demo', title='The complete security demonstration',
         learn='Everything together in 36 steps: PostgreSQL, Istio, Keycloak, the realm, five Java applications, single sign-on, roles, service accounts, and optionally mutual TLS, KEDA and monitoring.',
         grocery='Opening day of the whole shopping centre: the building is checked, the guards are hired, the membership desk opens, every shop is stocked, and inspectors walk through with a checklist.',
         school='The first day of a new school: rooms, timetable, pupil cards, door plan and fire drill - in the right order, each ticked off.',
         needs=['kubectl', 'helm', 'Docker', 'about 8 GB of free memory in the cluster'], doc='45-Hands-On-Labs.md', local=False,
         check=['check-prerequisites --for all', 'check-cluster-access', 'check-available-memory', 'get-cluster-capacity'],
         setup=['run-complete-demo {NS} --with-mtls'],
         verify=['verify-complete-demo {NS}'],
         test=['deploy-curl-test-pod {NS}', 'run-sso-tests {NS}', 'run-security-tests {NS}', 'run-mtls-tests {NS}'],
         cleanup=['cleanup-test-pods {NS}', 'cleanup-complete-demo {NS}'], confirm=True,
         expect='verify-complete-demo reports every part as present and ready; the three test suites end with RESULT: PASS.',
         trouble=['diagnose-sso', 'diagnose-istio', 'diagnose-keycloak', 'get-deployment-inventory']),
    dict(id='23-image-upgrade', title='Upgrade an image without downtime, and go back',
         learn='How one list holds the image version of every service, how a new version is started next to the old one and tested before any user reaches it, how Istio moves the requests over step by step - and how to go back.',
         grocery='New till software is tried in one extra checkout lane first. A staff member tests it, then one of ten customers is sent there, then all. If it misbehaves, everybody goes back to the old lanes, which never closed.',
         school='A new edition of a textbook is tried in one extra classroom first. If it works, all classes switch. If not, the pupils go back to the rooms with the old books, which were never cleared.',
         needs=['kubectl', 'helm', 'Istio and the routes (examples 05 and 06)', 'java-api-server from example 04 or 11, with two pods',
                'a second image version 1.0.1 that the cluster can pull: build it (build-java-docker-image) or give the running build a second tag (tag-docker-image), then load-java-image-kind or push-java-docker-image',
                'a test pod (deploy-curl-test-pod; with STRICT mutual TLS deploy-mesh-test-pod and --from-pod tk-mesh-test)'],
         doc='46-Image-List-and-Upgrades.md', local=False,
         check=['check-prerequisites', 'list-images --kind application', 'compare-images {NS}', 'check-image-upgrade-prerequisites {NS} --name java-api-server'],
         setup=['upgrade-image {NS} --name java-api-server --tag 1.0.1 --hold'],
         verify=['get-image-upgrade-status {NS} --name java-api-server', 'test-image-candidate {NS} --name java-api-server', 'get-running-images {NS}'],
         test=['rollback-image-upgrade {NS} --name java-api-server', 'upgrade-image {NS} --name java-api-server --tag 1.0.1', 'compare-images {NS}', 'list-images --kind application'],
         cleanup=['rollback-image-upgrade {NS} --name java-api-server'], confirm=True,
         expect='Setup ends with all requests on the new version 1.0.1 while version 1.0.0 still runs. The first test line goes back in seconds; the second upgrades completely, and compare-images says SAME. Cleanup rolls version 1.0.0 out again. The image list then shows 1.0.0 as current and 1.0.1 as previous.',
         trouble=['get-image-upgrade-status', 'diagnose-image-pull', 'diagnose-503', 'get-virtual-services']),
]


NUMBER_WORDS = {22: 'Twenty-two', 23: 'Twenty-three', 24: 'Twenty-four', 25: 'Twenty-five'}


def load_index():
    with open(os.path.join(ROOT, 'SCRIPT-INDEX.json'), encoding='utf-8') as fh:
        doc = json.load(fh)
    return {s['name']: s for s in doc['scripts']}


def check_step(index, example, line):
    words = line[2:].split(' ') if line.startswith('? ') else line.split(' ')
    name = words[0]
    if name not in index:
        return ['%s: unknown script %s' % (example, name)]
    known = {a['name'] for a in index[name]['arguments']} | COMMON
    out = []
    if '{NS}' in words and 'namespace' not in known:
        out.append('%s: %s has no --namespace option' % (example, name))
    for w in words:
        if w.startswith('{NS:') and w[4:-1] not in known:
            out.append('%s: %s has no option --%s' % (example, name, w[4:-1]))
    flags = {a['name'] for a in index[name]['arguments'] if a['kind'] == 'flag'}
    i = 1
    while i < len(words):
        w = words[i]
        if w == '{NS}' or w.startswith('{NS:'):
            i += 1
            continue
        if not w.startswith('--'):
            out.append('%s: %s: unexpected word %s' % (example, name, w))
            i += 1
            continue
        opt = w[2:]
        if opt not in known:
            out.append('%s: %s has no option --%s' % (example, name, opt))
        if opt in flags or opt in ('dry-run', 'yes'):
            i += 1
        else:
            if i + 1 >= len(words) or words[i + 1].startswith('--') or words[i + 1].startswith('{NS'):
                out.append('%s: %s: option --%s needs a value' % (example, name, opt))
            i += 2
    required = [a['name'] for a in index[name]['arguments'] if a['required']]
    for r in required:
        if '--' + r not in words and not (r == 'namespace' and '{NS}' in words):
            out.append('%s: %s needs --%s' % (example, name, r))
    return out


def steps_text(ex, fname, key, title, index):
    lines = ['# example: ' + ex['id'], '# step: ' + fname, '# title: ' + title,
             '# about: ' + ABOUT[key] % ex['title'].lower()]
    if key == 'cleanup' and ex['confirm']:
        lines.append('# confirm: yes')
    lines.append('#')
    lines.append('# One toolkit script per line: NAME, then its arguments (single spaces).')
    lines.append('# {NS} becomes "--namespace VALUE" when the step is started with --namespace;')
    lines.append('# {NS:option} becomes "--option VALUE" then; {LATEST:FOLDER} is the newest')
    lines.append('# sub-folder of FOLDER.')
    lines.append('# A line that starts with "? " is optional: a failure does not stop the example.')
    lines += ex[key]
    return '\n'.join(lines) + '\n'


ABOUT = {
    'check': 'Checks the tools and the access that the example "%s" needs. Reads only.',
    'setup': 'Creates what the example "%s" is about.',
    'verify': 'Confirms that the setup of the example "%s" is in place. Reads only.',
    'test': 'Exercises the example "%s" and shows the results.',
    'cleanup': 'Removes what the example "%s" created - and only that.',
}

SH = '''#!/usr/bin/env bash
# Example %(id)s - step %(n)s of 5: %(title)s.
# The steps are listed in %(fname)s.steps; this file only starts them.
# Help: ./%(fname)s.sh --help
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec bash "$HERE/../_lib/run-example.sh" "$HERE/%(fname)s.steps" "$@"
'''

BAT = '''@echo off\r
rem Example %(id)s - step %(n)s of 5: %(title)s.\r
rem The steps are listed in %(fname)s.steps; this file only starts them.\r
rem Help: %(fname)s.bat /?\r
rem Runs from any folder, also from paths with spaces. No WSL or Git Bash.\r
setlocal\r
if not defined TK_PSEXE (\r
  set "TK_PSEXE=powershell.exe"\r
  where pwsh.exe >nul 2>nul && set "TK_PSEXE=pwsh.exe"\r
)\r
if not defined TK_PS_EXECUTION_POLICY set "TK_PS_EXECUTION_POLICY=Bypass"\r
"%%TK_PSEXE%%" -NoLogo -NoProfile -ExecutionPolicy %%TK_PS_EXECUTION_POLICY%% -File "%%~dp0..\\_lib\\Invoke-Example.ps1" "%%~dp0%(fname)s.steps" %%*\r
exit /b %%ERRORLEVEL%%\r
'''


def readme(ex, index):
    o = []
    o.append('# Example %s: %s' % (ex['id'][:2], ex['title']))
    o.append('')
    o.append('## What you will learn')
    o.append('')
    o.append(ex['learn'])
    o.append('')
    o.append('## Picture it')
    o.append('')
    o.append('**In a grocery store:** ' + ex['grocery'])
    o.append('')
    o.append('**In a school:** ' + ex['school'])
    o.append('')
    o.append('## What you need')
    o.append('')
    for n in ex['needs']:
        o.append('- ' + n)
    if ex.get('local'):
        o.append('')
        o.append('This example is made for a local cluster (Kind or Docker Desktop), where the image built on your computer can be used directly. On AKS or another remote cluster the image must first be pushed to a registry: see example 20 and `push-java-docker-image`.')
    o.append('')
    o.append('Use a test cluster. The examples create and delete things in the namespace you name; never point them at production.')
    o.append('')
    o.append('## The five steps')
    o.append('')
    o.append('Run them in order, from this folder. Every step accepts `--profile`, `--namespace`, `--context`, `--dry-run` and `--help`.')
    o.append('')
    o.append('| Step | Linux and macOS | Windows |')
    o.append('|---|---|---|')
    for fname, key, title in STEP_FILES:
        extra = ' --yes' if key == 'cleanup' and ex['confirm'] else ''
        o.append('| %s | `./%s.sh --profile kind --namespace demo%s` | `%s.bat --profile kind --namespace demo%s` |' % (title, fname, extra, fname, extra))
    o.append('')
    o.append('Preview first: add `--dry-run` to the setup and cleanup steps. Scripts that only read run normally in a dry run; scripts that change something show what they would do.')
    o.append('')
    o.append('If a step stops, read the message, fix the cause, and continue where it stopped: `./02-setup.sh --from 3`.')
    o.append('')
    o.append('## What every step runs')
    o.append('')
    o.append('An example is only a list. Each line is one script of the toolkit that you can also run by itself.')
    for fname, key, title in STEP_FILES:
        o.append('')
        o.append('### %s (`%s`)' % (title, fname))
        o.append('')
        o.append('| Script | What it does |')
        o.append('|---|---|')
        for line in ex[key]:
            optional = line.startswith('? ')
            name = (line[2:] if optional else line).split(' ')[0]
            purpose = index[name]['purpose'] + (' *(optional step)*' if optional else '')
            o.append('| `%s` | %s |' % (name, purpose.replace('|', '\\|')))
    o.append('')
    o.append('The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).')
    o.append('')
    o.append('## What you should see')
    o.append('')
    o.append(ex['expect'])
    o.append('')
    o.append('## If something goes wrong')
    o.append('')
    o.append('| Run this | It tells you |')
    o.append('|---|---|')
    for name in ex['trouble']:
        o.append('| `%s` | %s |' % (name, index[name]['purpose'].replace('|', '\\|')))
    o.append('')
    o.append('More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and [docs/34-Common-Errors.md](../../docs/34-Common-Errors.md).')
    o.append('')
    o.append('## Clean up')
    o.append('')
    if ex['confirm']:
        o.append('`05-cleanup` removes what this example created, and only that. It deletes things, so it asks for a clear yes:')
        o.append('')
        o.append('```bash')
        o.append('./05-cleanup.sh --profile kind --namespace demo --dry-run   # look first')
        o.append('./05-cleanup.sh --profile kind --namespace demo --yes       # then delete')
        o.append('```')
        o.append('')
        o.append('Every cleanup line is optional: a part that was never created is skipped with a note. The namespace itself and anything you created by hand are left alone.')
    else:
        o.append('This example creates nothing in the cluster. `05-cleanup` shows the toolkit\'s inventory, so you can see that nothing was left behind.' + (' The folder it wrote on this computer can be deleted by hand.' if ex['id'] in ('19-backup-restore', '21-airgap') else ''))
    o.append('')
    o.append('## Read more')
    o.append('')
    o.append('- [docs/%s](../../docs/%s)' % (ex['doc'], ex['doc']))
    o.append('- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) - the same examples as guided exercises')
    o.append('- [SCRIPT-INDEX.html](../../SCRIPT-INDEX.html) - every script, searchable offline')
    return '\n'.join(o) + '\n'


def main():
    check_only = '--check' in sys.argv
    index = load_index()
    problems = []
    files = {}
    for ex in EXAMPLES:
        for fname, key, title in STEP_FILES:
            for line in ex[key]:
                problems += check_step(index, ex['id'], line)
        for name in ex['trouble']:
            if name not in index:
                problems.append('%s: unknown script in trouble list: %s' % (ex['id'], name))
        if not os.path.exists(os.path.join(ROOT, 'docs', ex['doc'])) and '--no-docs' not in sys.argv:
            problems.append('%s: missing docs/%s' % (ex['id'], ex['doc']))
    if problems:
        print('\n'.join(problems))
        return 1
    for ex in EXAMPLES:
        base = os.path.join('examples', ex['id'])
        files[os.path.join(base, 'README.md')] = readme(ex, index)
        for n, (fname, key, title) in enumerate(STEP_FILES, 1):
            v = dict(id=ex['id'], n=n, title=title.lower(), fname=fname)
            files[os.path.join(base, fname + '.steps')] = steps_text(ex, fname, key, title, index)
            files[os.path.join(base, fname + '.sh')] = SH % v
            files[os.path.join(base, fname + '.bat')] = BAT % v
    idx = ['# Examples', '',
           '%s worked examples, from "look at a cluster" to the complete security demonstration and an upgrade without downtime. Each folder has five steps that you run in order:' % NUMBER_WORDS.get(len(EXAMPLES), str(len(EXAMPLES))),
           '', '1. `01-check-prerequisites` - what the example needs (reads only)', '2. `02-setup` - create it',
           '3. `03-verify` - confirm it is in place (reads only)', '4. `04-test` - exercise it',
           '5. `05-cleanup` - remove what the example created, and only that', '',
           'A step is a short list of toolkit scripts (`NN-name.steps`). The `.sh` and `.bat` files only start the shared runner in `_lib/`, so an example never repeats what a script does - and every line of an example can also be run by itself.',
           '', 'Options of every step: `--profile`, `--namespace`, `--context`, `--kubeconfig`, `--dry-run`, `--yes`, `--from NUMBER`, `--list`, `--help`.', '',
           'Use a test cluster (Kind, Docker Desktop or a dedicated cluster). Never point the examples at production.', '',
           '| Example | You learn | Needs |', '|---|---|---|']
    for ex in EXAMPLES:
        idx.append('| [%s](%s/README.md) | %s | %s |' % (ex['id'], ex['id'], ex['learn'].replace('|', '\\|'), ', '.join(ex['needs'])))
    idx += ['', 'The examples build on each other in this order: 01 to 04 need only a cluster; 05 to 07 add Istio; 08 to 10 add PostgreSQL and Keycloak; 11 to 15 add the Java applications and their security; 16 and 17 add autoscaling and monitoring; 18 to 21 are independent; 22 does everything at once.',
            '', 'Guided exercises with questions and answers: [docs/45-Hands-On-Labs.md](../docs/45-Hands-On-Labs.md).']
    files[os.path.join('examples', 'README.md')] = '\n'.join(idx) + '\n'
    stale = 0
    for rel, text in files.items():
        path = os.path.join(ROOT, rel)
        old = None
        if os.path.exists(path):
            with open(path, encoding='utf-8', newline='') as fh:
                old = fh.read()
        if old == text:
            continue
        stale += 1
        if check_only:
            print('out of date: ' + rel)
            continue
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, 'w', encoding='utf-8', newline='') as fh:
            fh.write(text)
        if rel.endswith('.sh'):
            os.chmod(path, 0o755)
    if check_only:
        return 1 if stale else 0
    print('Wrote %d example folders (%d files, %d changed).' % (len(EXAMPLES), len(files), stale))
    return 0


if __name__ == '__main__':
    sys.exit(main())
