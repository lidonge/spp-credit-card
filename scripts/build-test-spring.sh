#!/usr/bin/env bash
# Build the platform for the Spring Boot + MyBatis target and run the .spptest suites as JUnit 5 (H2 by default).
# For PostgreSQL 16 set SPP_VERIFY_PG_URL, SPP_VERIFY_PG_USER and SPP_VERIFY_PG_PASSWORD with an isolated database.
# Needs JDK 25, Maven and a Basic CLI jar built from spp-basic with the Spring cross-domain support (BASIC_CLI_JAR).
# Usage: scripts/build-test-spring.sh [output directory]
#
# The develop environment deploys all domains in one LOCAL application (cardplatform). cardadapters declares only remote
# adapter contracts, so it is left out. The mapper statements are read from resources/mappers and must sit inside the
# source tree. Three .spptest files name the SPP application of a former multi-application layout; the staged copy
# names cardplatform. Test cases the Spring harness cannot express (quantum-service unit dispatch, fakes of quantum
# services) are skipped and listed in the emit report (SPP_SPRING_SKIP_UNSUPPORTED_TESTS).
set -euo pipefail
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
: "${BASIC_CLI_JAR:?Set BASIC_CLI_JAR to the Basic CLI jar}"
out="${1:-$here/spp/.work-spring}"
stage="$(mktemp -d)"
trap "rm -rf \"$stage\"" EXIT
mkdir -p "$stage/src" "$stage/tests"
cp -R "$here/spp/src/." "$stage/src/"
rm -rf "$stage/src/cardadapters"
cp -R "$here/spp/resources/mappers" "$stage/src/mappers"
python3 "$here/scripts/quote-mapper-identifiers.py" "$stage/src/mappers/"*.xml
cp "$here/spp/tests/"*.spptest "$stage/tests/"
sed -i.bak "s/^application card[a-z]*app;/application cardplatform;/" "$stage/tests/"*.spptest && rm -f "$stage/tests/"*.bak
rm -rf "$out"
export SPP_SPRING_SKIP_UNSUPPORTED_TESTS=true
java --add-exports=jdk.compiler/com.sun.tools.javac.api=ALL-UNNAMED --add-exports=jdk.compiler/com.sun.tools.javac.code=ALL-UNNAMED \
  --add-exports=jdk.compiler/com.sun.tools.javac.file=ALL-UNNAMED --add-exports=jdk.compiler/com.sun.tools.javac.parser=ALL-UNNAMED \
  --add-exports=jdk.compiler/com.sun.tools.javac.tree=ALL-UNNAMED --add-exports=jdk.compiler/com.sun.tools.javac.util=ALL-UNNAMED \
  -jar "$BASIC_CLI_JAR" build --target spring-mybatis --environment develop --package com.servpp.cardplatform --group-id com.servpp \
  --source "$stage/src" --tests "$stage/tests" --out "$out"
cd "$out"
mvn -q test
