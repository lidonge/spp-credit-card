#!/usr/bin/env bash
# Negative calls: each must answer the expected status with an application/problem+json body (405 comes from the proxy).
# Usage: BASE=http://127.0.0.1:18181 ./negative.sh      (run journey.sh 1 first)
set -uo pipefail
BASE="${BASE:-http://127.0.0.1:${SANDBOX_WEB_PORT:-18181}}"; fail=0
chk() {  # name expected-status METHOD path [json]
  local out code ct
  out="$(curl --noproxy '*' -s -D- -X "$3" "$BASE$4" -H 'Content-Type: application/json' ${5:+-d "$5"})"
  code="$(printf %s "$out" | head -1 | awk '{print $2}')"
  ct="$(printf %s "$out" | grep -i '^content-type' | tr -d '\r')"
  if [ "$code" = "$2" ] && { [ "$2" = 405 ] || printf %s "$ct" | grep -qi 'problem+json'; }; then
    echo "ok   $1 -> $code ${ct#*: } $(printf %s "$out" | tail -1 | cut -c1-120)"
  else echo "FAIL $1 -> $code ($ct)"; fail=1; fi
}
chk "malformed JSON body"           400 POST /card-accounts '{not json'
chk "unknown card account"          404 POST /card-accounts/NOSUCH '{}'
chk "unknown card"                  404 GET  /cards/0000000000000000
chk "status change not allowed"     422 POST /card-accounts/A1/change-account-status '{"issuerPool":{"poolId":"POOL"},"statusChange":{"target":"ACTIVE"}}'
chk "unknown path"                  404 GET  /no-such-path
chk "method not allowed (proxy)"    405 DELETE /cards/1
exit $fail
