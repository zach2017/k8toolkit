# 47-airgap - Air-Gapped Installation

Install the platform in a network that cannot reach the internet. The work
has two halves:

  OUTSIDE (a computer with internet access)
    list what is needed, download charts and images, pack them into a
    bundle with checksums:  list-required-*, download-required-*,
    export-image-archives, generate-offline-bundle

  INSIDE (the restricted network)
    check the bundle, load or mirror the images and charts into the internal
    registry, point the toolkit at it, install:  validate-offline-bundle,
    import-image-archives, mirror-container-images, mirror-helm-charts,
    rewrite-image-references, check-internal-registry,
    check-internal-repositories, install-offline-components

What is needed is read from config/versions.yaml - the same pinned versions
the installation scripts use. Internal sources are set in your profile
(config/airgap.env.example): REGISTRY_HOST, AIRGAP_CHART_DIR or
INTERNAL_HELM_OCI, INTERNAL_MAVEN_REPO_URL, proxy settings and a private CA.
Works with any registry that speaks the Docker registry protocol: Azure
Container Registry, Harbor, Artifactory, Nexus.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `get-version-matrix` | Show the pinned version of every component the toolkit installs or uses. | No | `./get-version-matrix.sh ` |
| `list-required-charts` | List the Helm charts (name, version, repository) that an installation needs. | No | `./list-required-charts.sh ` |
| `list-required-images` | List the container images an installation needs - the pinned ones and, with --chart-dir, the images inside downloaded charts. | No | `./list-required-images.sh ` |
| `list-required-tools` | List the command-line tools and versions that must be available inside the restricted network. | No | `./list-required-tools.sh ` |
| `download-required-tools` | Show where to download each command-line tool and how to verify it (the toolkit does not download programs for you). | No | `./download-required-tools.sh ` |
| `download-required-charts` | Download every pinned Helm chart as an archive into a folder (run where the internet is reachable). | No | `./download-required-charts.sh --dry-run` |
| `download-required-images` | Pull every pinned container image to this computer's Docker (run where the internet is reachable). | No | `./download-required-images.sh --dry-run` |
| `export-image-archives` | Save every pinned container image as a .tar file for transport into the restricted network. | No | `./export-image-archives.sh --dry-run` |
| `import-image-archives` | Load image archives (.tar files) into this computer's Docker - the first step inside the restricted network. | No | `./import-image-archives.sh --dry-run` |
| `mirror-container-images` | Copy every pinned container image into the internal registry (pull, tag, push). | No | `./mirror-container-images.sh --registry registry.internal.example.com/mirror --dry-run` |
| `mirror-helm-charts` | Push downloaded chart archives to an internal OCI registry. | No | `./mirror-helm-charts.sh --target oci://registry.internal.example.com/charts --dry-run` |
| `rewrite-image-references` | Write the settings that make the toolkit use mirrored images - a table from public name to internal name and a profile snippet. | No | `./rewrite-image-references.sh --registry registry.internal.example.com/mirror` |
| `generate-offline-bundle` | Build a complete offline bundle - charts, image archives, the version list and checksums (run where the internet is reachable). | No | `./generate-offline-bundle.sh --dry-run` |
| `validate-offline-bundle` | Check an offline bundle after transport - every file against its checksum, and that all pinned charts are there. | No | `./validate-offline-bundle.sh ` |
| `check-internal-registry` | Check that an internal registry is configured, that the toolkit's own test images point at it, and - optionally - that this computer can pull from it. | No | `./check-internal-registry.sh --profile airgap` |
| `check-internal-repositories` | Check that charts and Java libraries come from internal sources - settings, files on disk and reachability. | No | `./check-internal-repositories.sh --profile airgap` |
| `install-offline-components` | Check that everything is ready for an offline installation, then show the installation commands in order (the normal install scripts do the work). | No | `./install-offline-components.sh --profile airgap` |

More: [docs/35-Air-Gapped-Installation.md](../../docs/35-Air-Gapped-Installation.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://helm.sh/docs/topics/registries/>
- <https://docs.docker.com/reference/cli/docker/image/save/>
- <https://istio.io/latest/docs/setup/install/helm/>
