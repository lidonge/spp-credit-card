#!/usr/bin/env bash
# start | stop | reset (stop, start on a fresh in-memory H2, seed). Env: JAVA_HOME, JAR, PORT (default 8091), ADDR (default 127.0.0.1)
set -uo pipefail
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
JAR="${JAR:-$here/app.jar}"; PORT="${PORT:-8091}"; ADDR="${ADDR:-127.0.0.1}"; PIDF="${PIDF:-$here/app.pid}"; LOG="${LOG:-$here/app.log}"
stop() { [ -f "$PIDF" ] && kill "$(cat "$PIDF")" 2>/dev/null; for i in $(seq 20); do [ -f "$PIDF" ] && kill -0 "$(cat "$PIDF")" 2>/dev/null && sleep 1 || break; done; rm -f "$PIDF"; }
start() {
  nohup "${JAVA_HOME:+$JAVA_HOME/bin/}java" -Xms256m -Xmx768m -XX:+ExitOnOutOfMemoryError -jar "$JAR" \
    --server.port="$PORT" --server.address="$ADDR" --spring.config.additional-location="optional:file:$here/sandbox.properties" \
    > "$LOG" 2>&1 & echo $! > "$PIDF"
  for i in $(seq 60); do curl -sf -o /dev/null "http://127.0.0.1:$PORT/v3/api-docs" && return 0; sleep 1; done; echo "did not start"; return 1
}
case "${1:-}" in
  start) start;;
  stop) stop;;
  reset) stop; start && BASE="http://127.0.0.1:$PORT" "$here/seed.sh" > "$LOG.seed" 2>&1 && python3 "$here/patch-openapi.py" "http://127.0.0.1:$PORT" "$here/openapi.json" >> "$LOG.seed" 2>&1 || { echo "reset failed (see $LOG.seed)"; exit 1; };;
  *) echo "usage: $0 start|stop|reset"; exit 2;;
esac
