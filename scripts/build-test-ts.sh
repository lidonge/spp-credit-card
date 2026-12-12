#!/usr/bin/env bash
# Build the platform for the TypeScript target (NestJS + Kysely, one PostgreSQL database) and run the .spptest suites as Vitest.
# Needs JDK 25, Node 22, a Basic CLI jar built from spp-basic with the ts-nest cross-domain support (BASIC_CLI_JAR) and an
# isolated PostgreSQL 16 database (DATABASE_URL). Usage: scripts/build-test-ts.sh [output directory]
#
# The develop environment deploys all domains in one LOCAL application (cardplatform). cardadapters declares only remote
# adapter contracts, so it is left out of the TypeScript build. The mapper statements are read from resources/mappers and
# must sit inside the source tree. The six quantum "unit test" blocks of cardaccount.spptest have no TypeScript
# translation yet and are skipped; everything else runs.
set -euo pipefail
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
: "${BASIC_CLI_JAR:?Set BASIC_CLI_JAR to the Basic CLI jar}"
: "${DATABASE_URL:?Set DATABASE_URL to an isolated PostgreSQL 16 database}"
out="${1:-$here/spp/.work-ts}"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/src" "$stage/tests"
cp -R "$here/spp/src/." "$stage/src/"
rm -rf "$stage/src/cardadapters"
cp -R "$here/spp/resources/mappers" "$stage/src/mappers"
cp "$here/spp/tests/"*.spptest "$stage/tests/"
python3 - "$stage/tests" <<'PY'
import glob, re, sys
for f in glob.glob(sys.argv[1] + "/*.spptest"):
    s = open(f).read()
    t = re.sub(r'^unit test "[^"]*" for \w+ \{\n.*?^\}\n\n?', '', s, flags=re.S | re.M)
    if t != s:
        open(f, "w").write(t)
PY
rm -rf "$out"
java -jar "$BASIC_CLI_JAR" build --target ts-nest --environment develop --source "$stage/src" --tests "$stage/tests" --out "$out"
cd "$out"
npm ci --no-audit --no-fund
npm run format
npm run build
npm test -- --reporter=default --reporter=json --outputFile=vitest-results.json
