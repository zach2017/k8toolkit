# School Store image.
#
# We build this SAME file three times, once per Java version:
#   docker build --build-arg JAVA_VERSION=17 -t school-store:1.0.0-java17 app/
#   docker build --build-arg JAVA_VERSION=21 -t school-store:1.0.0-java21 app/
#   docker build --build-arg JAVA_VERSION=25 -t school-store:1.0.0-java25 app/
#
# (Script scripts/06-build-images.sh does this for you.)

ARG JAVA_VERSION=17

# ---- Stage 1: "the kitchen" --------------------------------------------------
# The big JDK image has the compiler. We only use it to cook the code.
FROM eclipse-temurin:${JAVA_VERSION}-jdk AS build
WORKDIR /src
COPY SchoolStore.java Knock.java ./
RUN javac -d /out SchoolStore.java Knock.java

# ---- Stage 2: "the lunch tray" -----------------------------------------------
# The small JRE image can run Java but cannot compile it. Smaller image =
# faster to move around and fewer things that can have security holes.
FROM eclipse-temurin:${JAVA_VERSION}-jre
WORKDIR /app
COPY --from=build /out/ /app/

# Taste test: if this Java cannot run our app, fail the build NOW.
RUN ["java", "-cp", "/app", "SchoolStore", "--check"]

# Never run as root. 10001 is just a plain user number with no special powers.
USER 10001:10001

EXPOSE 8080
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75", "-cp", "/app", "SchoolStore"]
