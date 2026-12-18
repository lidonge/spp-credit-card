#!/usr/bin/env bash
# Manage a disposable local Docker sandbox. See README.md for environment variables.
set -euo pipefail
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
variant="${1:-}"
action="${2:-}"
case "$variant" in
  native)
    export SANDBOX_JAR=app.jar SANDBOX_PROPERTIES=sandbox.properties
    export SANDBOX_WEB_PORT="${SANDBOX_WEB_PORT:-18181}" SANDBOX_APP_PORT="${SANDBOX_APP_PORT:-18182}"
    ;;
  bian)
    export SANDBOX_JAR=bian/app-bian.jar SANDBOX_PROPERTIES=bian/sandbox.properties
    export SANDBOX_WEB_PORT="${SANDBOX_WEB_PORT:-18191}" SANDBOX_APP_PORT="${SANDBOX_APP_PORT:-18192}"
    ;;
  *) echo "Usage: $0 native|bian start|reset|stop" >&2; exit 2 ;;
esac

project="${SANDBOX_PROJECT:-cc-sandbox-$variant}"
runtime="${SANDBOX_RUNTIME_DIR:-$here/runtime/$variant}"
python="${SANDBOX_PYTHON:-python3}"
fill="${SANDBOX_FILL_UPSTREAM:-}"
key="${SANDBOX_TURNSTILE_SITE_KEY:-}"
compose=(docker compose --project-directory "$here" -p "$project")
base="http://127.0.0.1:$SANDBOX_APP_PORT"

case "$variant" in
  native) seed_marker=openapi.json ;;
  bian) seed_marker=seed-examples.json ;;
esac

case "$action" in
  stop) exec "${compose[@]}" --profile postgres down ;;
  start|reset) ;;
  *) echo "Usage: $0 native|bian start|reset|stop" >&2; exit 2 ;;
esac

if [[ "$action" == start && -n "$("${compose[@]}" ps -q app)" ]]; then
  if [[ ! -f "$runtime/$seed_marker" ]]; then
    echo "Sandbox started without completing its seed. Use reset to retry." >&2
    exit 1
  fi
  echo "Sandbox already running at http://127.0.0.1:$SANDBOX_WEB_PORT/; use reset to reseed."
  exit 0
fi
if [[ ! -f "$here/$SANDBOX_JAR" ]]; then
  echo "Build $SANDBOX_JAR first. See sandbox/README.md." >&2
  exit 1
fi
if [[ -n "$fill" && ! "$fill" =~ ^[A-Za-z0-9._-]+:[0-9]+$ ]]; then
  echo "SANDBOX_FILL_UPSTREAM must be a hostname or IPv4 address followed by a port." >&2
  exit 2
fi
if [[ ! "$key" =~ ^[A-Za-z0-9_-]*$ ]]; then
  echo "Invalid SANDBOX_TURNSTILE_SITE_KEY." >&2
  exit 2
fi

database="${SANDBOX_DB:-h2}"
case "$database" in
  h2)
    export SANDBOX_JDBC_URL='jdbc:h2:mem:cardplatform;DB_CLOSE_DELAY=-1'
    export SANDBOX_DB_USER=sa SANDBOX_DB_PASSWORD= SANDBOX_SQL_INIT_MODE=embedded
    ;;
  postgres)
    : "${SANDBOX_DB_PASSWORD:?Set SANDBOX_DB_PASSWORD for the disposable PostgreSQL container}"
    export SANDBOX_DB_USER="${SANDBOX_DB_USER:-sandbox}" SANDBOX_DB_PASSWORD
    export SANDBOX_JDBC_URL=jdbc:postgresql://db:5432/sandbox SANDBOX_SQL_INIT_MODE=always
    compose+=(--profile postgres)
    ;;
  *) echo "SANDBOX_DB must be h2 or postgres." >&2; exit 2 ;;
esac

mkdir -p "$runtime"
export SANDBOX_RUNTIME_DIR="$(cd -- "$runtime" && pwd)"
if [[ "$variant" == native ]]; then
  export SANDBOX_FILL_PROXY='return 503;'
  if [[ -n "$fill" ]]; then
    export SANDBOX_FILL_PROXY="proxy_pass http://$fill;"
  fi
  cp -- "$here/nginx.conf" "$here/fill-plugin.js" "$here/fill-hints.json" "$runtime/"
  if [[ ! -f "$runtime/cloudflare-realip.conf" ]]; then
    cp -- "$here/cloudflare-realip.conf.lan" "$runtime/cloudflare-realip.conf"
  fi
else
  if [[ "$action" == start || ! -f "$runtime/dist/index.html" ]]; then
    "$python" "$here/bian/build-specs.py" --cache "$runtime/spec-cache" --out "$runtime/dist"
  fi
  "$python" "$here/bian/build-nginx.py" --listen-address 0.0.0.0 --listen-port 8081 \
    --upstream-port 8080 --dist /sandbox/dist --seed-file /sandbox/seed-examples.json \
    --out "$runtime/nginx.conf"
fi

if [[ "$action" == reset ]]; then
  "${compose[@]}" --profile postgres down
fi
rm -f -- "$runtime/openapi.json" "$runtime/fill-fixtures.json" "$runtime/seed-examples.json"
if [[ "$database" == postgres ]]; then
  "${compose[@]}" --profile postgres up -d --wait db
fi
"${compose[@]}" up -d --build app proxy
for ((attempt=0; attempt<60; attempt++)); do
  if curl --noproxy '*' -fs -o /dev/null "$base/v3/api-docs"; then
    break
  fi
  sleep 1
done
if (( attempt == 60 )); then
  "${compose[@]}" logs --tail 60 app >&2
  exit 1
fi

if [[ "$variant" == native ]]; then
  BASE="$base" "$here/seed.sh"
  BASE="$base" "$here/seed-demo.sh" "$runtime"
  "$python" "$here/patch-openapi.py" "$base" "$runtime/openapi.json"
  echo "Native Swagger UI at http://127.0.0.1:$SANDBOX_WEB_PORT/swagger-ui/"
else
  web_base="http://127.0.0.1:$SANDBOX_WEB_PORT"
  probe_status="$(curl --noproxy '*' -sS -o /dev/null -w '%{http_code}' --max-time 10 \
    -X PUT "$web_base/bian/CreditCard/DEMO1/Charge/CHARGE-DEMO/Update")"
  if [[ "$probe_status" != 501 ]]; then
    echo "BIAN UpdateCharge probe returned HTTP $probe_status (expected 501)." >&2
    exit 1
  fi
  "$python" "$here/bian/seed-bian.py" --port "$SANDBOX_APP_PORT" \
    --output "$runtime/seed-examples.json" --fill-dist "$runtime/dist"
  echo "BIAN Swagger UI at $web_base/bian/"
fi
