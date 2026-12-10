#!/usr/bin/env bash
# Install a pre-push hook that runs the identifier scan on the work tree and on
# every commit about to be pushed. Needs the private denylist (see
# scripts/scan-identifiers.sh).
set -euo pipefail
root="$(git rev-parse --show-toplevel)"
hook="$(git rev-parse --git-path hooks)/pre-push"
cat > "$hook" <<'HOOK'
#!/usr/bin/env bash
set -euo pipefail
root="$(git rev-parse --show-toplevel)"
zero=0000000000000000000000000000000000000000
"$root/scripts/scan-identifiers.sh" --tree
while read -r local_ref local_sha remote_ref remote_sha; do
  [ "$local_sha" = "$zero" ] && continue
  if [ "$remote_sha" = "$zero" ]; then
    range="$local_sha"
  else
    range="$remote_sha..$local_sha"
  fi
  "$root/scripts/scan-identifiers.sh" --commits "$range"
done
HOOK
chmod +x "$hook"
echo "installed $hook"
