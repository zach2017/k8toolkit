# Shared application files

Files that are identical in every demonstration application live here once:

| Here | Copied to each application as |
|---|---|
| `maven-wrapper/mvnw`, `mvnw.cmd`, `.mvn/wrapper/maven-wrapper.properties` | the Maven Wrapper (builds without an installed Maven) |
| `Dockerfile.template` | `Dockerfile` (build inside Docker) |
| `Dockerfile.prebuilt.template` | `Dockerfile.prebuilt` (image from a jar built on the host) |
| `dockerignore`, `dockerignore.prebuilt.template`, `gitignore` | `.dockerignore`, `Dockerfile.prebuilt.dockerignore`, `.gitignore` |
| `static/` | `src/main/resources/static/` of the applications with web pages |

Each application folder is complete on its own (Docker builds only see their
own folder), so the copies are real files. After changing something here run:

```bash
python3 tools/sync-applications.py          # copy
python3 tools/sync-applications.py --check  # only compare (used by the tests)
```

## About the Maven Wrapper

`mvnw` and `mvnw.cmd` are the unchanged "only-script" scripts produced by the
official Apache Maven Wrapper plugin, version 3.3.4 (Apache License 2.0). They
download the Maven version named in `.mvn/wrapper/maven-wrapper.properties`
the first time you use them.

* To verify the download, add a line `distributionSha256Sum=<sha256>` with the
  checksum published on https://maven.apache.org/download.cgi .
* In an air-gapped network set `MVNW_REPOURL` to your internal repository, or
  use an installed Maven (`--use-system-maven` in the build scripts).
