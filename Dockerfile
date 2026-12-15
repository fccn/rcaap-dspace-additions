# This file is based on the DSpace 9 Dockerfile

# This image will be published as rcaap/dspace
# See https://github.com/fccn/rcaap-dspace-additions for usage details
#
# - note: default tag for branch: rcaap/dspace: rcaap/dspace:latest

# build:
# docker build -t rcaap/dspace -f Dockerfile .

# This Dockerfile uses JDK17 by default.
# To build with other versions, use "--build-arg JDK_VERSION=[value]"
ARG JDK_VERSION=17

# ###################
# NOTE:
# DSPACE_VERSION is the tag of the DSpace release that is cloned and customized.
# The "dspace-dependencies" image is tagged as "dspace-<major>.<minor>".
# ###################
ARG DSPACE_VERSION=9.4

# Step 0 - Get the DSpace source code and apply the RCAAP customizations
FROM alpine:3.20 AS source
ARG DSPACE_VERSION
RUN apk add --no-cache git
WORKDIR /dspace-src

# GitHub clone from DSpace
RUN git clone --depth 1 -b dspace-${DSPACE_VERSION} https://github.com/DSpace/DSpace.git /dspace-src

# The additions module (custom Java classes)
RUN rm -rf /dspace-src/dspace/modules/additions
COPY pom.xml /dspace-src/dspace/modules/additions/pom.xml
COPY src /dspace-src/dspace/modules/additions/src

# The overlay: files that override the DSpace source tree at the same relative path
COPY overlay/ /dspace-src/

# use Virtual Metadata from OpenAIRE settings
RUN mv /dspace-src/dspace/config/spring/api/virtual-metadata.xml.openaire4 /dspace-src/dspace/config/spring/api/virtual-metadata.xml

# Step 1 - Run Maven Build
FROM dspace/dspace-dependencies:dspace-${DSPACE_VERSION} AS build
ARG TARGET_DIR=dspace-installer
WORKDIR /app
# The dspace-installer directory will be written to /install
USER root
RUN mkdir /install \
    && chown -Rv dspace: /install \
    && chown -Rv dspace: /app
USER dspace
COPY --chown=dspace --from=source /dspace-src /app/
# Build DSpace
# Copy the dspace-installer directory to /install.  Clean up the build to keep the docker image small
# Maven flags here ensure that we skip building test environment and skip all code verification checks.
# These flags speed up this compilation as much as reasonably possible.
ENV MAVEN_FLAGS="-P-test-environment -Denforcer.skip=true -Dcheckstyle.skip=true -Dlicense.skip=true -Dxml.skip=true"
RUN mvn --no-transfer-progress package ${MAVEN_FLAGS} && \
  mv /app/dspace/target/${TARGET_DIR}/* /install && \
  mvn clean
# Remove the server webapp to keep image small.
RUN rm -rf /install/webapps/server/

# Step 2 - Run Ant Deploy
FROM eclipse-temurin:${JDK_VERSION} AS ant_build
ARG TARGET_DIR=dspace-installer
# COPY the /install directory from 'build' container to /dspace-src in this container
COPY --from=build /install /dspace-src
WORKDIR /dspace-src
# Install Apache Ant
RUN apt-get update \
    && apt-get install -y --no-install-recommends ant \
    && apt-get purge -y --auto-remove \
    && rm -rf /var/lib/apt/lists/*
# Run necessary 'ant' deploy scripts
RUN ant init_installation update_configs update_code update_webapps

# Step 3 - Start up DSpace via Runnable JAR
FROM eclipse-temurin:${JDK_VERSION}
# "dspace__P__dir" is setting the value of the "dspace.dir" configuration. This is our installation directory.
ENV dspace__P__dir=/dspace
# Copy the /dspace directory from 'ant_build' container to /dspace in this container
COPY --from=ant_build /dspace $dspace__P__dir
WORKDIR $dspace__P__dir
# Need host command for "[dspace]/bin/make-handle-config"
RUN apt-get update \
    && apt-get install -y --no-install-recommends host \
    && apt-get purge -y --auto-remove \
    && rm -rf /var/lib/apt/lists/*
# Create dspace folder for assets
RUN mkdir -p /srv/rcaap/dspace/assetstore

# Adding Certificate Authority support for Open Policy Finder (formerly Sherpa)
COPY docker/sherpa.pem /tmp/_ca.pem
RUN openssl x509 -in /tmp/_ca.pem -inform pem -out /tmp/_ca.der -outform der \
    && keytool -importcert -noprompt -alias startssl -cacerts -storepass changeit -file /tmp/_ca.der \
    && rm -f /tmp/_ca.pem /tmp/_ca.der

# Expose Tomcat port (8080) & Handle Server HTTP port (8000)
EXPOSE 8080 8000
# Give java extra memory (2GB)
ENV JAVA_OPTS=-Xmx2000m
# On startup, run DSpace Runnable JAR (uses the "dspace.dir" setting defined in "dspace__P__dir" env variable)
ENTRYPOINT ["java", "-jar", "webapps/server-boot.jar"]
