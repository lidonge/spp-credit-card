#!/usr/bin/env bash
# Sandbox: emit the Spring Boot + MyBatis project (no tests) for the public try-it sandbox.
# Usage: BASIC_CLI_JAR=... scripts/sandbox-emit.sh <out dir>
set -euo pipefail
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
: "${BASIC_CLI_JAR:?Set BASIC_CLI_JAR}"
out="${1:?output dir}"
stage="$(mktemp -d)"; trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/src"
cp -R "$here/spp/src/." "$stage/src/"
cp -R "$here/spp/resources/mappers" "$stage/src/mappers"
# Public REST: the credit-card sources declare no APP "web" block, so the sandbox appends one per domain in the STAGED
# copy only (APP layer, business .spp untouched). Every scenario is exposed unless listed in sandbox/exclude-scenarios.txt.
for app in "$stage"/src/*/*.app; do
  dir="$(dirname "$app")"; dom="$(basename "$dir")"
  names="$(cat "$dir"/*.spp | grep -E '^(readonly +)?Scenario( +(serial|parallel))? +[A-Za-z0-9_]+' \
    | sed -E 's/^(readonly +)?Scenario( +(serial|parallel))? +([A-Za-z0-9_]+).*/\4/' | sort -u)"
  [ -n "$names" ] || continue
  { printf '\nweb {\n'
    for n in $names; do
      grep -qxE "($dom/)?$n" <(grep -v '^#' "$here/sandbox/exclude-scenarios.txt") || printf '    expose %s;\n' "$n"
    done
    printf '}\n'; } >> "$app"
done
rm -rf "$out"
java --add-exports=jdk.compiler/com.sun.tools.javac.api=ALL-UNNAMED --add-exports=jdk.compiler/com.sun.tools.javac.code=ALL-UNNAMED \
  --add-exports=jdk.compiler/com.sun.tools.javac.file=ALL-UNNAMED --add-exports=jdk.compiler/com.sun.tools.javac.parser=ALL-UNNAMED \
  --add-exports=jdk.compiler/com.sun.tools.javac.tree=ALL-UNNAMED --add-exports=jdk.compiler/com.sun.tools.javac.util=ALL-UNNAMED \
  -jar "$BASIC_CLI_JAR" build --target spring-mybatis --environment develop --package com.servpp.cardplatform --group-id com.servpp \
  --source "$stage/src" --out "$out"
