# java-home - the public landing page

**What it is:** a small web page that everybody may open without signing in.
It explains the demonstration and links to the applications that do need a
sign-in.

**Analogy:** the entrance hall of a school. Anybody can walk in and read the
signs on the wall. The signs tell you which room needs a pass.

| | |
|---|---|
| Java / framework | Java 25, Spring Boot 4.2.1 (Spring MVC, Thymeleaf, Spring Security, Actuator) |
| Port | 8080 (pages), 8081 (health and metrics) - on your own computer 9080 / 9081 |
| Sign-in | none - the page is public |
| Kubernetes Service | `java-home`, routed from `https://home.demo.local` |

## Pages and endpoints

| Address | Who | What |
|---|---|---|
| `GET /` | everybody | the landing page with the **Sign in** button |
| `GET /css/**`, `/js/**`, `/favicon.svg` | everybody | style sheet, script and icon packaged with the application |
| `GET /actuator/health/liveness`, `/readiness` (port 8081) | Kubernetes | health probes |
| `GET /actuator/prometheus` (port 8081) | Prometheus | metrics |
| anything else | nobody | refused with HTTP 403 |

Design: white and IBM-inspired blue, light and dark mode (follows the
operating system; the button remembers another choice), usable on a phone.
Nothing is loaded from the internet, so it also works in an air-gapped network.

## Settings

| Environment variable | Default | Meaning |
|---|---|---|
| `APP_LINK_WEB_CLIENT` | `https://app.demo.local` | address of java-web-client |
| `APP_LINK_API` | `https://api.demo.local` | address of java-api-server |
| `APP_LINK_ADMIN` | `https://admin.demo.local` | address of java-admin |
| `APP_LINK_KEYCLOAK` | `https://keycloak.demo.local` | address of Keycloak |
| `APP_REALM` | `demorealm` | Keycloak realm |
| `APP_SHOW_GATEWAY_USER` | `false` | show the user name passed on by a sign-in proxy at the gateway |
| `APP_GATEWAY_USER_HEADER` | `X-Auth-Request-Preferred-Username` | header with that name |
| `SPRING_PROFILES_ACTIVE` | `local` | `local`, `kind`, `aks`, `generic`, `production`, `test` |
| `SERVER_PORT`, `MANAGEMENT_SERVER_PORT` | 8080, 8081 | ports |

Switch `APP_SHOW_GATEWAY_USER` on only behind a gateway that sets the header
itself (OAuth2 Proxy with `set_xauthrequest`). A browser could otherwise send
any name. The name is only displayed; it is never used for a decision.

## Build, test, run

```bash
# with the toolkit scripts (from the toolkit folder)
scripts/29-java-build/test-java-project.sh --name java-home
scripts/29-java-build/build-java-application.sh --name java-home
scripts/29-java-build/run-java-application.sh --name java-home     # http://localhost:9080

# or directly
./mvnw test
./mvnw package
java -jar target/java-home.jar
```

Windows: use the `.bat` scripts, or `mvnw.cmd test`.

## Container image and deployment

```bash
scripts/29-java-build/build-java-docker-image.sh --name java-home --tag 1.0.0
scripts/29-java-build/load-java-image-kind.sh --name java-home --tag 1.0.0      # Kind
scripts/30-java-deploy/deploy-java-home.sh --namespace demo --tag 1.0.0 --profile kind
scripts/30-java-deploy/get-java-application-status.sh --name java-home --namespace demo
```

The image runs as the unprivileged user 10001 with a read-only file system.

## Security notes

* Only the listed addresses exist; everything else is refused.
* A Content-Security-Policy header allows only the packaged styles and scripts.
* No cookies and no sessions are created.

## Test status

The tests in `src/test` could not be run where this toolkit was produced (no
JDK 25 and no access to Maven Central there). Run `test-java-project` on your
computer; see `TEST-RESULTS.md` at the root of the toolkit.
