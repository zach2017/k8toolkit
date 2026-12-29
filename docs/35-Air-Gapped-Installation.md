# Air-Gapped Installation

> Install the platform where there is no internet: list, download, seal, carry in, verify, mirror, install.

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

An air-gapped network has no connection to the internet. Nothing can be downloaded during the installation, so everything must be brought in beforehand: charts, container images, tools and Java libraries.

## 2. Why it matters

Many organisations keep important systems away from the internet on purpose. There, an installation that quietly reaches for a public registry fails - or worse, tells you about a hole in the wall.

## 3. How it works

**Outside**, on a computer with internet access, you list what is needed (from the same pinned versions the installation uses), download it and seal it into a bundle with checksums. **Inside**, you check the seal, load the images into the internal registry, and point the toolkit at internal sources.

With the `airgap` profile the install scripts take charts from a folder or an internal registry and images from REGISTRY_HOST. `install-offline-components` refuses to say "ready" while a source is missing, so that nothing falls back to a public address unnoticed.

## 4. Grocery store analogy

An air-gapped cluster is like a store on an island with no delivery road: everything it needs must be packed on a boat in advance.

## 5. School analogy

An air-gapped cluster is like a school on an island: every book it needs must be shipped in advance.

## 6. Architecture diagram

**Air-gapped deployment**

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

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- Outside: `helm`, Docker, internet access.
- Inside: `kubectl`, `helm`, Docker (to load and push images), an internal registry.
- A trusted way to carry files in.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Outside: `list-required-charts`, `list-required-images`, `list-required-tools`.
2. Outside: `generate-offline-bundle` (with `--dry-run` first).
3. Carry the bundle and the toolkit inside.
4. Inside: `validate-offline-bundle`.
5. Inside: `import-image-archives`, then `mirror-container-images` and `mirror-helm-charts`.
6. Inside: `rewrite-image-references`, and copy its lines into `config/airgap.env`.
7. Inside: `check-internal-registry`, `check-internal-repositories`, `install-offline-components`.
8. Install as usual with `--profile airgap`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `REGISTRY_HOST` | `(empty)` | Internal registry (and path) for all images. |
| `AIRGAP_CHART_DIR` | `(empty)` | Folder with chart archives. |
| `INTERNAL_HELM_OCI` | `(empty)` | Internal OCI registry for charts. |
| `INTERNAL_HELM_REPO_URL` | `(empty)` | Internal chart repository. |
| `INTERNAL_MAVEN_REPO_URL` | `(empty)` | Internal Maven repository for the Java builds. |
| `HTTP_PROXY_URL` | `(empty)` | HTTP proxy, if one must be used. |
| `NO_PROXY_LIST` | `(empty)` | Names that must not go through the proxy. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| List the Helm charts (name, version, repository) that an installation needs | `./scripts/47-airgap/list-required-charts.sh` | `scripts\47-airgap\list-required-charts.bat` |
| List the container images an installation needs - the pinned ones and, with --chart-dir, the images inside downloaded charts | `./scripts/47-airgap/list-required-images.sh` | `scripts\47-airgap\list-required-images.bat` |
| List the command-line tools and versions that must be available inside the restricted network | `./scripts/47-airgap/list-required-tools.sh` | `scripts\47-airgap\list-required-tools.bat` |
| Build a complete offline bundle - charts, image archives, the version list and checksums (run where the internet is reachable) | `./scripts/47-airgap/generate-offline-bundle.sh --dry-run` | `scripts\47-airgap\generate-offline-bundle.bat --dry-run` |
| Check an offline bundle after transport - every file against its checksum, and that all pinned charts are there | `./scripts/47-airgap/validate-offline-bundle.sh` | `scripts\47-airgap\validate-offline-bundle.bat` |
| Load image archives (.tar files) into this computer's Docker - the first step inside the restricted network | `./scripts/47-airgap/import-image-archives.sh --dry-run` | `scripts\47-airgap\import-image-archives.bat --dry-run` |
| Copy every pinned container image into the internal registry (pull, tag, push) | `./scripts/47-airgap/mirror-container-images.sh --registry registry.internal.example.com/mirror --dry-run` | `scripts\47-airgap\mirror-container-images.bat --registry registry.internal.example.com/mirror --dry-run` |
| Push downloaded chart archives to an internal OCI registry | `./scripts/47-airgap/mirror-helm-charts.sh --target oci://registry.internal.example.com/charts --dry-run` | `scripts\47-airgap\mirror-helm-charts.bat --target oci://registry.internal.example.com/charts --dry-run` |
| Write the settings that make the toolkit use mirrored images - a table from public name to internal name and a profile snippet | `./scripts/47-airgap/rewrite-image-references.sh --registry registry.internal.example.com/mirror` | `scripts\47-airgap\rewrite-image-references.bat --registry registry.internal.example.com/mirror` |
| Check that an internal registry is configured, that the toolkit's own test images point at it, and - optionally - that this computer can pull from it | `./scripts/47-airgap/check-internal-registry.sh --profile airgap` | `scripts\47-airgap\check-internal-registry.bat --profile airgap` |
| Check that charts and Java libraries come from internal sources - settings, files on disk and reachability | `./scripts/47-airgap/check-internal-repositories.sh --profile airgap` | `scripts\47-airgap\check-internal-repositories.bat --profile airgap` |
| Check that everything is ready for an offline installation, then show the installation commands in order (the normal install scripts do the work) | `./scripts/47-airgap/install-offline-components.sh --profile airgap` | `scripts\47-airgap\install-offline-components.bat --profile airgap` |

## 11. Explanation of every command

### `list-required-charts`

List the Helm charts (name, version, repository) that an installation needs.

An air-gapped cluster is like a store on an island with no delivery road: everything it needs must be packed on a boat in advance. This script lists the offline artifacts that exist right now.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/47-airgap/list-required-charts.sh --output csv --output-file ./output/required-charts.csv`

### `list-required-images`

List the container images an installation needs - the pinned ones and, with --chart-dir, the images inside downloaded charts.

An air-gapped cluster is like a store on an island with no delivery road: everything it needs must be packed on a boat in advance. This script lists the offline artifacts that exist right now.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/47-airgap/list-required-images.sh --output csv --output-file ./output/required-images.csv`

### `list-required-tools`

List the command-line tools and versions that must be available inside the restricted network.

An air-gapped cluster is like a store on an island with no delivery road: everything it needs must be packed on a boat in advance. This script lists the offline artifacts that exist right now.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `toolkit script: get-tool-versions`

### `generate-offline-bundle`

Build a complete offline bundle - charts, image archives, the version list and checksums (run where the internet is reachable).

Packing for an expedition to a place without shops: you write the list at home, pack everything, tick it off, and seal the boxes. At the destination you first check the seals - then you unpack.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `toolkit script: download-required-charts --output-dir <output-dir>/charts`
  - `toolkit script: download-required-images`
  - `toolkit script: export-image-archives --output-dir <output-dir>/images`
- **Another example:** `./scripts/47-airgap/generate-offline-bundle.sh`

### `validate-offline-bundle`

Check an offline bundle after transport - every file against its checksum, and that all pinned charts are there.

An air-gapped cluster is like a store on an island with no delivery road: everything it needs must be packed on a boat in advance. This script checks the offline artifacts against the rules before anything is applied.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/47-airgap/validate-offline-bundle.sh --bundle-dir /media/usb/offline-bundle`

### `import-image-archives`

Load image archives (.tar files) into this computer's Docker - the first step inside the restricted network.

An air-gapped cluster is like a store on an island with no delivery road: everything it needs must be packed on a boat in advance. This script loads saved offline artifacts into the target system.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/47-airgap/import-image-archives.sh`

### `mirror-container-images`

Copy every pinned container image into the internal registry (pull, tag, push).

An air-gapped cluster is like a store on an island with no delivery road: everything it needs must be packed on a boat in advance. This script copies the offline artifacts into your own registry or repository.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/47-airgap/mirror-container-images.sh --registry registry.internal.example.com/mirror`

### `mirror-helm-charts`

Push downloaded chart archives to an internal OCI registry.

An air-gapped cluster is like a store on an island with no delivery road: everything it needs must be packed on a boat in advance. This script copies the offline artifacts into your own registry or repository.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/47-airgap/mirror-helm-charts.sh --target oci://registry.internal.example.com/charts`

### `rewrite-image-references`

Write the settings that make the toolkit use mirrored images - a table from public name to internal name and a profile snippet.

After moving house every address in your address book is wrong. This script writes the new address book: for every public image name, the name under which it now lives in your own registry.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/47-airgap/rewrite-image-references.sh --registry registry.internal.example.com/mirror --output-dir ./output/airgap --force`

### `check-internal-registry`

Check that an internal registry is configured, that the toolkit's own test images point at it, and - optionally - that this computer can pull from it.

An air-gapped cluster is like a store on an island with no delivery road: everything it needs must be packed on a boat in advance. This script inspects the offline artifacts and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `docker pull --quiet <test-image>`
- **Another example:** `./scripts/47-airgap/check-internal-registry.sh --registry registry.internal.example.com/mirror --test-image registry.internal.example.com/mirror/curlimages/curl:8.24.0`

### `check-internal-repositories`

Check that charts and Java libraries come from internal sources - settings, files on disk and reachability.

An air-gapped cluster is like a store on an island with no delivery road: everything it needs must be packed on a boat in advance. This script inspects the offline artifacts and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `curl --silent --output <devnull> --max-time 15 --write-out %{http_code} <maven>`
- **Another example:** `./scripts/47-airgap/check-internal-repositories.sh --profile airgap --output json`

### `install-offline-components`

Check that everything is ready for an offline installation, then show the installation commands in order (the normal install scripts do the work).

Before a ship leaves the harbour the captain walks the checklist: fuel, water, charts. Only when every box is ticked does the ship sail. This script is that walk - the sailing itself is done by the normal install scripts.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `toolkit script: validate-offline-bundle --bundle-dir <bundle-dir>`
  - `toolkit script: check-internal-repositories`
  - `toolkit script: check-internal-registry`
- **Another example:** `./scripts/47-airgap/install-offline-components.sh --profile airgap --bundle-dir ./offline-bundle`

## 12. Expected output

| Script | What you should see |
|---|---|
| `list-required-charts` | The requested information on standard output. Progress and hints go to standard error. |
| `list-required-images` | The requested information on standard output. Progress and hints go to standard error. |
| `list-required-tools` | The requested information on standard output. Progress and hints go to standard error. |
| `generate-offline-bundle` | The requested information on standard output. Progress and hints go to standard error. |
| `validate-offline-bundle` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `import-image-archives` | The requested information on standard output. Progress and hints go to standard error. |
| `mirror-container-images` | The requested information on standard output. Progress and hints go to standard error. |
| `mirror-helm-charts` | The requested information on standard output. Progress and hints go to standard error. |
| `rewrite-image-references` | The requested information on standard output. Progress and hints go to standard error. |
| `check-internal-registry` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-internal-repositories` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `install-offline-components` | The requested information on standard output. Progress and hints go to standard error. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/47-airgap/validate-offline-bundle.sh` - Check an offline bundle after transport - every file against its checksum, and that all pinned charts are there.
- `./scripts/47-airgap/check-internal-registry.sh --profile airgap` - Check that an internal registry is configured, that the toolkit's own test images point at it, and - optionally - that this computer can pull from it.
- `./scripts/47-airgap/check-internal-repositories.sh --profile airgap` - Check that charts and Java libraries come from internal sources - settings, files on disk and reachability.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Forgetting the images inside third-party charts. | Run `list-required-images` with `--chart-dir` after downloading the charts. |
| Images for the wrong processor type. | The bundle is built for the processor of the computer that made it. Build it on a matching machine. |
| Skipping the checksum check. | A damaged archive fails in the middle of an installation. `import-image-archives` checks first and loads nothing if a file differs. |
| A proxy that swallows cluster traffic. | List the internal names (`.svc`, `.cluster.local`, the API server) in NO_PROXY_LIST. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| The bundle does not validate. | `validate-offline-bundle` |
| Pods cannot pull from the internal registry. | `diagnose-image-pull` |
| A chart is still fetched from the internet. | `check-internal-repositories` |
| The registry certificate is not trusted. | `diagnose-certificate` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Checksums prove that nothing changed on the way. They do not prove who made the bundle: carry it on trusted media, or sign the checksum file with your organisation's tool.
- Registry and repository passwords are handled by `docker login`, `helm registry login` and your Maven settings - never by the toolkit.
- After installing, list the images that really run (`get-pod-images`) and look for public registry names.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Delete the bundle folder by hand when you no longer need it. Mirrored images stay in your registry until you remove them there.

## 18. Official links

- <https://kubernetes.io/docs/concepts/containers/images/#using-a-private-registry>
- <https://helm.sh/docs/topics/registries/>
- <https://docs.docker.com/reference/cli/docker/image/save/>
- <https://istio.io/latest/docs/setup/install/helm/>

---

Next: [Production Readiness](36-Production-Readiness.md) - Back to the [list of guides](README.md).
