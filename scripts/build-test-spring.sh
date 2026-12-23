#!/usr/bin/env bash
# Build the platform for the Spring Boot + MyBatis target and run the .spptest suites as JUnit 5 (H2 by default).
# For PostgreSQL 16 set SPP_VERIFY_PG_URL, SPP_VERIFY_PG_USER and SPP_VERIFY_PG_PASSWORD with an isolated database.
# Needs JDK 25, Maven and a Basic CLI jar built from spp-basic with the Spring cross-domain support (BASIC_CLI_JAR).
# Usage: scripts/build-test-spring.sh [output directory]
#
# The develop environment deploys all domains in one LOCAL application (cardplatform). cardadapters declares only remote
# adapter contracts; they live in spp/pro/src (Pro build only), so the Community build never sees them. The mapper statements are read from resources/mappers and must sit inside the
# source tree. Test cases the Spring harness cannot express (quantum-service unit dispatch, fakes of quantum
# services) are skipped and listed in the emit report (SPP_SPRING_SKIP_UNSUPPORTED_TESTS).
set -euo pipefail
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
: "${BASIC_CLI_JAR:?Set BASIC_CLI_JAR to the Basic CLI jar}"
out="${1:-$here/spp/.work-spring}"
stage="$(mktemp -d)"
trap "rm -rf \"$stage\"" EXIT
mkdir -p "$stage/src" "$stage/tests"
cp -R "$here/spp/src/." "$stage/src/"
cp -R "$here/spp/resources/mappers" "$stage/src/mappers"
cp "$here/spp/tests/"*.spptest "$stage/tests/"
rm -rf "$out"
export SPP_SPRING_SKIP_UNSUPPORTED_TESTS=true
if [ -n "${SPP_VERIFY_PG_URL:-}" ]; then
  # The generated app reads SPRING_DATASOURCE_* from the environment (it overrides the H2 default in application.properties).
  export SPRING_DATASOURCE_URL="$SPP_VERIFY_PG_URL"
  export SPRING_DATASOURCE_USERNAME="${SPP_VERIFY_PG_USER:?set SPP_VERIFY_PG_USER with SPP_VERIFY_PG_URL}"
  export SPRING_DATASOURCE_PASSWORD="${SPP_VERIFY_PG_PASSWORD:?set SPP_VERIFY_PG_PASSWORD with SPP_VERIFY_PG_URL}"
fi
java --add-exports=jdk.compiler/com.sun.tools.javac.api=ALL-UNNAMED --add-exports=jdk.compiler/com.sun.tools.javac.code=ALL-UNNAMED \
  --add-exports=jdk.compiler/com.sun.tools.javac.file=ALL-UNNAMED --add-exports=jdk.compiler/com.sun.tools.javac.parser=ALL-UNNAMED \
  --add-exports=jdk.compiler/com.sun.tools.javac.tree=ALL-UNNAMED --add-exports=jdk.compiler/com.sun.tools.javac.util=ALL-UNNAMED \
  -jar "$BASIC_CLI_JAR" build --target spring-mybatis --environment develop --package com.servpp.cardplatform --group-id com.servpp \
  --source "$stage/src" --tests "$stage/tests" --out "$out" | tee "$stage/emit.json"
cd "$out"
status=0
mvn -q test || status=$?
python3 - "$stage/emit.json" "$out/target/surefire-reports" <<'PY'
import glob, json, re, sys
skipped = []
for line in open(sys.argv[1]):
    if line.startswith('{"ok"'):
        skipped = json.loads(line)["result"]["project"].get("skippedTests", [])
run = failed = 0
for report in glob.glob(sys.argv[2] + "/*.txt"):
    m = re.search(r"Tests run: (\d+), Failures: (\d+), Errors: (\d+)", open(report).read())
    if m:
        run += int(m[1]); failed += int(m[2]) + int(m[3])
print("%d passed, %d failed, %d skipped (unsupported on Spring: %s)" % (run - failed, failed, len(skipped), "; ".join(skipped) or "none"))
PY
exit $status
