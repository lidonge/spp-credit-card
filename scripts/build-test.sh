#!/usr/bin/env bash
# Build the platform with the S++ Basic SDK and run its native tests (spp test).
# Needs JDK 25 (JAVA_HOME) and the Basic CLI jar (BASIC_CLI_JAR); the Basic Maven
# artifacts must be installed in the local repository (mvn -Pbasic -DskipTests install
# in a spp-basic checkout). Usage: scripts/build-test.sh [spp test options]
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../spp"
: "${BASIC_CLI_JAR:?Set BASIC_CLI_JAR to the Basic CLI jar}"
: "${JAVA_HOME:?Set JAVA_HOME to JDK 25}"
export PATH="$JAVA_HOME/bin:$PATH"
work="${SPP_WORK:-$PWD/.work}"
rm -rf "$work"
mkdir -p "$work"
java -Djava.io.tmpdir="${TMPDIR:-/tmp}" -jar "$BASIC_CLI_JAR" check --source src --environment ${SPP_ENVIRONMENT:-develop} --format text
java -Djava.io.tmpdir="${TMPDIR:-$work}" -jar "$BASIC_CLI_JAR" generate --source src --output "$work/project" \
    --package com.servpp.cardplatform --environment ${SPP_ENVIRONMENT:-develop}
python3 ../scripts/stage-tests.py "$work/project" tests
# Mapper XML and other runtime resources of the APP layer (query services mapped to SQL)
if [ -d resources ]; then
    mkdir -p "$work/project/src/main/resources"
    cp -R resources/. "$work/project/src/main/resources/"
fi
cd "$work/project"
java -Djdk.xml.maxGeneralEntitySizeLimit=67108864 -Djdk.xml.totalEntitySizeLimit=67108864 \
    -jar "$BASIC_CLI_JAR" test "$@"
