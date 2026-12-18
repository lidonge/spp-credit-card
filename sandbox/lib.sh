# shared helpers: BASE=http://host:port ; call METHOD PATH JSON  -> prints status and body, fails on non-2xx
BASE="${BASE:-http://127.0.0.1:${SANDBOX_APP_PORT:-18182}}"
call() {
  local out code
  out="$(curl --noproxy '*' -s -w '\n%{http_code}' -X "$1" "$BASE$2" -H 'Content-Type: application/json' ${3:+-d "$3"})"
  code="${out##*$'\n'}"; out="${out%$'\n'*}"
  LAST="$out"
  echo "$1 $2 -> $code $out" | cut -c1-400
  case "$code" in 2*) ;; *) echo "FAILED"; return 1;; esac
}
