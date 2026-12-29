# Quick start

Ten minutes from an empty laptop to a running application - on a Kind cluster
that lives inside Docker and can be thrown away afterwards.

**Picture it:** before you manage a whole school, you practise in one empty
classroom. Kind is that classroom.

## 1. What you need

- Docker (Docker Desktop, or Docker Engine on Linux)
- `kubectl`, `helm` and `kind`

The toolkit does not install them for you. This shows what is there and where
to get what is missing:

```bash
./scripts/00-prerequisites/check-prerequisites.sh
```

```bat
scripts\00-prerequisites\check-prerequisites.bat
```

## 2. Create a cluster

```bash
kind create cluster --name demo-cluster --config manifests/kind/kind-cluster.yaml
```

The cluster file maps ports 80 and 443 of your computer (127.0.0.1 only) to
the gateway, so that a browser can reach the demonstration later.

## 3. Create your profile

```bash
./scripts/01-configuration/initialize-config.sh --name kind
./scripts/01-configuration/display-config.sh --profile kind
./scripts/00-prerequisites/check-cluster-access.sh --profile kind
```

```bat
scripts\01-configuration\initialize-config.bat --name kind
scripts\01-configuration\display-config.bat --profile kind
scripts\00-prerequisites\check-cluster-access.bat --profile kind
```

A profile is a small text file (`config/kind.env`) with your settings. What
you type on the command line always wins over the file.

## 4. Look around (nothing is changed)

```bash
./scripts/02-cluster/get-cluster-health.sh --profile kind
./scripts/05-nodes/get-nodes.sh --profile kind
./scripts/42-testing/search-scripts.sh --text certificate
```

## 5. Deploy the first application

Preview, then do it:

```bash
./scripts/46-demos/run-basic-demo.sh --profile kind --namespace demo --dry-run
./scripts/46-demos/run-basic-demo.sh --profile kind --namespace demo
./scripts/30-java-deploy/get-java-application-status.sh --profile kind --namespace demo --name java-home
```

```bat
scripts\46-demos\run-basic-demo.bat --profile kind --namespace demo --dry-run
scripts\46-demos\run-basic-demo.bat --profile kind --namespace demo
scripts\30-java-deploy\get-java-application-status.bat --profile kind --namespace demo --name java-home
```

This builds the image of the public home page inside Docker (the first build
downloads Java libraries and takes a few minutes), loads it into Kind and
installs it with Helm.

## 6. The whole platform

When you are ready for Istio, Keycloak, single sign-on and the rest:

```bash
./scripts/46-demos/run-complete-demo.sh --profile kind --namespace demo --dry-run
./scripts/46-demos/run-complete-demo.sh --profile kind --namespace demo --with-mtls
./scripts/21-istio-routing/configure-demo-hosts.sh --profile kind
./scripts/46-demos/verify-complete-demo.sh --profile kind --namespace demo
```

Then open `https://home.demo.local` in a browser. The certificate is signed by
the demonstration's own certificate authority, so the browser warns until you
trust that authority (see `docs/30-Certificate-Management.md`).

To sign in you need the demonstration passwords. They were generated into a
Kubernetes Secret and are never printed; this writes them into a private file
on your computer:

```bash
./scripts/27-keycloak-users/export-demo-user-credentials.sh --profile kind --yes
```

The complete demonstration needs about 8 GB of free memory. If a step stops,
read its message, fix the cause, and continue:

```bash
./scripts/46-demos/run-complete-demo.sh --profile kind --namespace demo --with-mtls --resume
```

## 7. Upgrade an application without downtime

The platform of step 6 runs `java-api-server` in version 1.0.0. Give the same
build a second tag, so that there is a "new version" to roll out, and load it
into Kind:

```bash
./scripts/17-docker/tag-docker-image.sh --source java-api-server:1.0.0 --target java-api-server:1.0.1
./scripts/29-java-build/load-java-image-kind.sh --profile kind --name java-api-server --tag 1.0.1
./scripts/11-networking/deploy-mesh-test-pod.sh --profile kind --namespace demo
```

Look at the image list, preview the upgrade, then do it:

```bash
./scripts/49-image-upgrades/list-images.sh --kind application
./scripts/49-image-upgrades/upgrade-image.sh --profile kind --name java-api-server --tag 1.0.1 --from-pod tk-mesh-test --dry-run
./scripts/49-image-upgrades/upgrade-image.sh --profile kind --name java-api-server --tag 1.0.1 --from-pod tk-mesh-test
./scripts/49-image-upgrades/compare-images.sh --profile kind --namespace demo
```

```bat
scripts\49-image-upgrades\list-images.bat --kind application
scripts\49-image-upgrades\upgrade-image.bat --profile kind --name java-api-server --tag 1.0.1 --from-pod tk-mesh-test --dry-run
scripts\49-image-upgrades\upgrade-image.bat --profile kind --name java-api-server --tag 1.0.1 --from-pod tk-mesh-test
scripts\49-image-upgrades\compare-images.bat --profile kind --namespace demo
```

The new version starts **next to** the old one, is tested, and gets the
requests in three steps: 10, 50 and 100 of every 100. The old version keeps
running until the new one has proven itself. Changed your mind? This goes
back, at any time:

```bash
./scripts/49-image-upgrades/rollback-image-upgrade.sh --profile kind --name java-api-server
```

**Picture it:** the store tries new till software in one extra checkout lane
first, and sends everybody back to the old lanes if it misbehaves. More in
[docs/46-Image-List-and-Upgrades.md](docs/46-Image-List-and-Upgrades.md).

## 8. Clean up

```bash
./scripts/46-demos/cleanup-complete-demo.sh --profile kind --namespace demo --dry-run
./scripts/46-demos/cleanup-complete-demo.sh --profile kind --namespace demo --yes
kind delete cluster --name demo-cluster
```

## Where next

- One topic at a time: [examples/README.md](examples/README.md)
- The ideas behind it: [docs/01-Getting-Started.md](docs/01-Getting-Started.md)
- Something went wrong: [docs/33-Troubleshooting.md](docs/33-Troubleshooting.md)
- What the scripts type, by hand, with Docker or Podman: [learn/tutorial.html](learn/tutorial.html)
- Test yourself and print a certificate: [learn/quiz.html](learn/quiz.html)
