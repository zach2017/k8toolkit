# docker

The Dockerfiles live next to what they build:

| What | Where |
|---|---|
| Each Java application | `applications/NAME/Dockerfile` (build inside Docker) and `applications/NAME/Dockerfile.prebuilt` (package a jar built on your computer) |
| The shared templates they are copied from | `applications/_shared/Dockerfile.template` and `Dockerfile.prebuilt.template` (`tools/sync-applications.py` keeps the copies equal) |

All images: three build stages, base images pinned to exact versions
(`config/versions.yaml`), a user that is not root (10001), no secrets inside.

Build, tag, inspect and push with the scripts in `scripts/17-docker` and
`scripts/29-java-build`. This folder is the place for Dockerfiles of your own
that do not belong to one application.

See [docs/13-Docker-Guide.md](../docs/13-Docker-Guide.md).
