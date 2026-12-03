# SPDX-FileCopyrightText: The openTCS Authors
# SPDX-License-Identifier: CC0-1.0

FROM eclipse-temurin:21-jdk-noble AS build

WORKDIR /src
COPY . .
RUN chmod +x gradlew \
    && ./gradlew --no-daemon :opentcs-kernel:installDist -PNO_BUILD_NUMBER=true

FROM eclipse-temurin:21-jre-noble

RUN apt-get update \
    && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/opentcs
COPY --from=build /src/opentcs-kernel/build/install/opentcs-kernel/ ./
RUN mkdir -p data log \
    && chown -R 1000:1000 data log

USER 1000:1000

EXPOSE 1099 55000-55010 55200 55300

HEALTHCHECK --interval=30s --timeout=5s --start-period=90s --retries=3 \
    CMD curl -fsS http://localhost:55200/v1/kernel/version >/dev/null || exit 1

ENTRYPOINT ["java", \
    "-enableassertions", \
    "-Dopentcs.base=.", \
    "-Dopentcs.home=.", \
    "-Dopentcs.configuration.provider=gestalt", \
    "-Dopentcs.configuration.reload.interval=10000", \
    "-Djava.util.logging.config.file=./config/logging.config", \
    "-XX:-OmitStackTraceInFastThrow", \
    "-cp", "lib/*:lib/openTCS-extensions/*", \
    "org.opentcs.kernel.RunKernel"]
