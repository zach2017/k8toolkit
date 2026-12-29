# =============================================================================
# java-service-client - container image, built completely inside Docker.
#
#   docker build -t REGISTRY/java-service-client:1.0.0 .
#   (or: scripts/29-java-build/build-java-docker-image.sh --name java-service-client --tag 1.0.0)
#
# Three stages:
#   build   - compiles the application with the Maven Wrapper and a JDK
#   layers  - splits the jar into layers (dependencies change rarely, your
#             code changes often; Docker then re-sends only the small layer)
#   runtime - a JRE only, a non-root user, nothing else
#
# Base images are pinned (never "latest"). Air-gapped builds: pass
#   --build-arg BUILD_IMAGE=registry.internal/eclipse-temurin:25.0.5.1_2-jdk-noble
#   --build-arg RUNTIME_IMAGE=registry.internal/eclipse-temurin:25.0.5.1_2-jre-noble
#   --build-arg MAVEN_MIRROR_URL=https://nexus.internal/repository/maven-public
# A repository that needs a password: give Maven your settings.xml as a build
# SECRET (it is not stored in any image layer):
#   docker build --secret id=maven_settings,src=$HOME/.m2/settings.xml ...
# Never pass passwords as --build-arg: build arguments stay in the image history.
# =============================================================================
ARG BUILD_IMAGE=eclipse-temurin:25.0.5.1_2-jdk-noble
ARG RUNTIME_IMAGE=eclipse-temurin:25.0.5.1_2-jre-noble

FROM ${BUILD_IMAGE} AS build
WORKDIR /workspace
ARG MAVEN_MIRROR_URL=
# The Maven Wrapper downloads Maven itself from this address when it is set.
ENV MVNW_REPOURL=${MAVEN_MIRROR_URL}
RUN if [ -n "${MAVEN_MIRROR_URL}" ]; then \
      mkdir -p /root/.m2 && \
      printf '<settings>\n  <mirrors>\n    <mirror>\n      <id>internal</id>\n      <mirrorOf>*</mirrorOf>\n      <url>%s</url>\n    </mirror>\n  </mirrors>\n</settings>\n' "${MAVEN_MIRROR_URL}" > /root/.m2/settings.xml; \
    fi
COPY mvnw pom.xml ./
COPY .mvn .mvn
COPY src src
# Tests run in the "test-java-project" script and in CI, not while building the image.
RUN --mount=type=secret,id=maven_settings,target=/root/.m2/settings-secret.xml,required=false \
    if [ -f /root/.m2/settings-secret.xml ]; then SETTINGS="--settings /root/.m2/settings-secret.xml"; else SETTINGS=""; fi; \
    sh ./mvnw --batch-mode --no-transfer-progress ${SETTINGS} -DskipTests package

FROM ${BUILD_IMAGE} AS layers
WORKDIR /layers
COPY --from=build /workspace/target/java-service-client.jar application.jar
RUN java -Djarmode=tools -jar application.jar extract --layers --destination extracted

FROM ${RUNTIME_IMAGE} AS runtime
LABEL org.opencontainers.image.title="java-service-client" \
      org.opencontainers.image.description="Machine client that calls the API with client credentials" \
      org.opencontainers.image.source="k8s-platform-toolkit/applications/java-service-client" \
      org.opencontainers.image.licenses="Apache-2.0"
# A fixed, unprivileged user. The Helm chart runs the container with the same
# numeric id (10001) and a read-only root file system.
RUN groupadd --system --gid 10001 app \
 && useradd --system --uid 10001 --gid 10001 --no-create-home --shell /usr/sbin/nologin app
WORKDIR /application
COPY --from=layers /layers/extracted/dependencies/ ./
COPY --from=layers /layers/extracted/spring-boot-loader/ ./
COPY --from=layers /layers/extracted/snapshot-dependencies/ ./
COPY --from=layers /layers/extracted/application/ ./
USER 10001:10001
EXPOSE 8080 8081
# Memory flags come from the environment (JAVA_TOOL_OPTIONS), set by the Helm chart.
ENTRYPOINT ["java", "-jar", "application.jar"]
