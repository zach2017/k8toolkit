# 17-docker - Docker

Inspect the local Docker installation and build, tag, push, pull, save,
load and inspect container images. These scripts talk to Docker on this
computer only; none of them touches a Kubernetes cluster.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `get-docker-status` | Check that Docker is installed, that its engine is running and how much CPU and memory it has. | No | `./get-docker-status.sh ` |
| `get-docker-version` | Show the versions of the Docker client, the Docker engine and the Buildx plugin. | No | `./get-docker-version.sh ` |
| `get-docker-images` | List the container images stored on this computer. | No | `./get-docker-images.sh ` |
| `get-docker-containers` | List Docker containers with image, status and published ports. | No | `./get-docker-containers.sh ` |
| `get-docker-networks` | List Docker networks, or show which containers are attached to one network. | No | `./get-docker-networks.sh ` |
| `get-docker-disk-usage` | Show how much disk space images, containers, volumes and the build cache use. | No | `./get-docker-disk-usage.sh ` |
| `build-docker-image` | Build a container image from a Dockerfile for the architecture of this computer. | No | `./build-docker-image.sh --image localhost:5001/java-api-server --tag 1.0.0 --context ./applications/java-api-server` |
| `build-multiarch-image` | Build one image for several CPU architectures with Docker Buildx and push it or save it as an archive. | No | `./build-multiarch-image.sh --image myregistry.azurecr.io/java-api-server --tag 1.0.0 --context ./applications/java-api-server --push` |
| `tag-docker-image` | Give an existing local image an additional name (for example the name of your registry). | No | `./tag-docker-image.sh --source java-api-server:1.0.0 --target localhost:5001/java-api-server:1.0.0` |
| `push-docker-image` | Upload a local image to its registry. | No | `./push-docker-image.sh --image localhost:5001/java-api-server --tag 1.0.0` |
| `pull-docker-image` | Download an image with a fixed tag or digest from its registry. | No | `./pull-docker-image.sh --image curlimages/curl:8.24.0` |
| `save-docker-image` | Write one or more local images to a tar archive (for transfer to a computer without internet). | No | `./save-docker-image.sh --image localhost:5001/java-api-server:1.0.0 --archive ./output/images.tar` |
| `load-docker-image` | Read images from a tar archive into the local Docker image list. | No | `./load-docker-image.sh --archive ./output/images.tar` |
| `inspect-docker-image` | Show the main facts of a local image (id, digests, architecture, size, user, ports, entrypoint). | No | `./inspect-docker-image.sh --image localhost:5001/java-api-server:1.0.0` |
| `get-image-digest` | Show the sha256 digest of an image, from the local copy or directly from the registry. | No | `./get-image-digest.sh --image myregistry.azurecr.io/java-api-server:1.0.0 --remote` |

More: [docs/07-Kind-Guide.md](../../docs/07-Kind-Guide.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://docs.docker.com/reference/cli/docker/>
- <https://docs.docker.com/build/building/multi-platform/>
- <https://docs.docker.com/build/building/best-practices/>
