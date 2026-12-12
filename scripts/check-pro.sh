#!/usr/bin/env bash
# Check the Pro / distributed variant: the Community domains (spp/src) plus the remote adapter contracts (spp/pro/src).
# The Community build (build-test.sh, build-test-ts.sh, build-test-spring.sh) never includes spp/pro because Community does
# not generate remote scope. This script needs an Enterprise-edition Basic CLI jar (BASIC_CLI_JAR) and JDK 25.
# Usage: scripts/check-pro.sh
set -euo pipefail
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
: "${BASIC_CLI_JAR:?Set BASIC_CLI_JAR to an Enterprise Basic CLI jar}"
: "${JAVA_HOME:?Set JAVA_HOME to JDK 25}"
export PATH="$JAVA_HOME/bin:$PATH"
stage="$(mktemp -d)"
trap "rm -rf \"$stage\"" EXIT
cp -R "$here/spp/src/." "$stage/"
cp -R "$here/spp/pro/src/." "$stage/"
java -jar "$BASIC_CLI_JAR" check --source "$stage" --environment testing --format text
