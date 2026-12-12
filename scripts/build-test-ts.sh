#!/usr/bin/env bash
# Build the platform for the TypeScript target (NestJS + Kysely, one PostgreSQL database) and run the .spptest suites as Vitest.
# Needs JDK 25, Node 22, a Basic CLI jar built from spp-basic with the ts-nest cross-domain support (BASIC_CLI_JAR) and an
# isolated PostgreSQL 16 database (DATABASE_URL). Usage: scripts/build-test-ts.sh [output directory]
#
# The develop environment deploys all domains in one LOCAL application (cardplatform). cardadapters declares only remote
# adapter contracts; they live in spp/pro/src (Pro build only), so the Community build never sees them. The mapper statements are read from resources/mappers and
# must sit inside the source tree.
set -euo pipefail
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
: "${BASIC_CLI_JAR:?Set BASIC_CLI_JAR to the Basic CLI jar}"
: "${DATABASE_URL:?Set DATABASE_URL to an isolated PostgreSQL 16 database}"
out="${1:-$here/spp/.work-ts}"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/src" "$stage/tests"
cp -R "$here/spp/src/." "$stage/src/"
cp -R "$here/spp/resources/mappers" "$stage/src/mappers"
cp "$here/spp/tests/"*.spptest "$stage/tests/"
rm -rf "$out"
java -jar "$BASIC_CLI_JAR" build --target ts-nest --environment develop --source "$stage/src" --tests "$stage/tests" --out "$out"
cd "$out"
npm ci --no-audit --no-fund
npm run format
npm run build
npm test -- --reporter=default --reporter=json --outputFile=vitest-results.json
