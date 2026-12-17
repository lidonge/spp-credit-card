#!/usr/bin/env bash
# Nightly reset for the Docker deployment: restart the app (fresh in-memory H2), seed it, refresh the patched OpenAPI.
# Cron (UTC):  0 3 * * *  /opt/ccsandbox/sandbox/reset.sh >> /var/log/ccsandbox-reset.log 2>&1
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p runtime
[ -f runtime/cloudflare-realip.conf ] || cp cloudflare-realip.conf.cloudflare runtime/cloudflare-realip.conf
docker compose restart app proxy
for i in $(seq 90); do curl -sf -o /dev/null http://127.0.0.1:8091/swagger-ui/index.html && break; sleep 1; done
# seed and patch through the app port inside the namespace (the proxy rate limit would throttle the seeding)
BASE=http://127.0.0.1:8092 ./seed.sh
python3 patch-openapi.py http://127.0.0.1:8092 runtime/openapi.json
echo "$(date -u +%FT%TZ) reset done"
