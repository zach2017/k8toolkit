# 29-java-build - Java Build

Build the seven Java 25 / Spring Boot demonstration applications in
applications/: compile, test, package, run on your own computer, and turn
them into container images.

Two ways to build:
  host    Maven runs on this computer (needs a JDK 25). Fast when you change
          code often. The scripts use the Maven Wrapper (mvnw / mvnw.cmd)
          that ships with every application, so Maven itself does not have
          to be installed.
  docker  Maven runs inside a Docker build (needs only Docker). Slower the
          first time, but the result does not depend on what is installed
          on this computer.

The applications: java-home, java-web-client, java-api-server,
java-service-client, java-admin, java-mtls-server, java-mtls-client.

Air-gapped networks: set INTERNAL_MAVEN_REPO_URL to your internal Maven
repository; a repository that needs a password is configured in your own
Maven settings file (--maven-settings), never on a command line.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `check-java-version` | Check that this computer has the Java version (a JDK 25) the demonstration applications are built with. | No | `./check-java-version.sh ` |
| `check-maven-version` | Check the Maven Wrapper of every application and, if Maven is installed, its version. | No | `./check-maven-version.sh ` |
| `clean-java-project` | Delete the build output (the target folder) of one application. | No | `./clean-java-project.sh --name java-api-server --dry-run` |
| `compile-java-project` | Compile the source code of one application (no tests, no jar). | No | `./compile-java-project.sh --name java-api-server` |
| `test-java-project` | Run the automated tests (JUnit) of one application. | No | `./test-java-project.sh --name java-api-server` |
| `package-java-project` | Build the runnable jar of one application (target/NAME.jar). | No | `./package-java-project.sh --name java-api-server` |
| `build-java-application` | Build one application - test and package it, and with --tag also build its container image. | No | `./build-java-application.sh --name java-api-server` |
| `build-all-java-applications` | Build all seven demonstration applications, one after the other. | No | `./build-all-java-applications.sh ` |
| `run-java-application` | Start one application on this computer from its built jar (stop it with Ctrl+C). | No | `./run-java-application.sh --name java-home` |
| `get-java-dependencies` | List the libraries one application uses (the Maven dependency tree). | No | `./get-java-dependencies.sh --name java-api-server` |
| `build-java-docker-image` | Build the container image of one application (multi-stage Dockerfile, non-root runtime user). | No | `./build-java-docker-image.sh --name java-api-server --tag 1.0.0` |
| `push-java-docker-image` | Push the container image of one application to its registry. | No | `./push-java-docker-image.sh --name java-api-server --tag 1.0.0 --profile aks` |
| `load-java-image-kind` | Copy the container image of one application into the nodes of a Kind cluster (no registry needed). | No | `./load-java-image-kind.sh --name java-api-server --tag 1.0.0` |

More: [docs/23-Java25-Spring-Boot.md](../../docs/23-Java25-Spring-Boot.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://docs.spring.io/spring-boot/index.html>
- <https://maven.apache.org/wrapper/>
- <https://docs.docker.com/build/building/multi-stage/>
- <https://adoptium.net/temurin/releases/?version=25>
