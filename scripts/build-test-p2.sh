#!/usr/bin/env bash
# Like build-test.sh, plus the stub domains in spp/stubs (billing and payment contracts that the P2 domains consume
# until the real cardbilling and cardpayment domains are merged). Usage: scripts/build-test-p2.sh [check|test options]
set -euo pipefail
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
: "${BASIC_CLI_JAR:?Set BASIC_CLI_JAR to the Basic CLI jar}"
: "${JAVA_HOME:?Set JAVA_HOME to JDK 25}"
export PATH="$JAVA_HOME/bin:$PATH"
work="${SPP_WORK:-$here/spp/.work-p2}"
rm -rf "$work"
mkdir -p "$work/src"
cp -r "$here"/spp/src/* "$work/src/"
for d in "$here"/spp/stubs/*; do
    [ -d "$work/src/$(basename "$d")" ] || cp -r "$d" "$work/src/"
done
# The application block (spp/src/cardproduct/cardproduct.app) lists the deployed domains; add the P2 and stub domains.
for d in "$work"/src/*/; do
    n="$(basename "$d")"
    grep -q "deploy $n;" "$work/src/cardproduct/cardproduct.app" || \
        sed -i "s/^        deploy cardledger;/        deploy cardledger;\n        deploy $n;/" "$work/src/cardproduct/cardproduct.app"
done
java -Djava.io.tmpdir="${TMPDIR:-/tmp}" -jar "$BASIC_CLI_JAR" check --source "$work/src" --environment testing --format text | grep -v "warn\]" || true
if [ "${1:-}" = "check" ]; then exit 0; fi
java -Djava.io.tmpdir="${TMPDIR:-$work}" -jar "$BASIC_CLI_JAR" generate --source "$work/src" --output "$work/project" \
    --package com.servpp.cardplatform --environment testing
python3 "$here/scripts/stage-tests.py" "$work/project" "$here/spp/tests"
cd "$work/project"
java -Djdk.xml.maxGeneralEntitySizeLimit=67108864 -Djdk.xml.totalEntitySizeLimit=67108864 \
    -jar "$BASIC_CLI_JAR" test "$@"
