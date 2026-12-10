#!/usr/bin/env bash
# Public-push gate: fail if the working tree, the staged changes or a range of
# commits contains any identifier from a private denylist.
#
# The denylist is NOT part of this repository. Point to it with --denylist or
# SPP_DENYLIST (default: ~/sppj/credit-card-private/denylist.txt).
#
# Denylist format, one entry per line ('#' starts a comment):
#   F <text>   whole-word fixed string, case-sensitive
#   R <ere>    whole-word extended regular expression, case-sensitive
#   I <ere>    extended regular expression, case-insensitive, matches anywhere
#
# Usage:
#   scripts/scan-identifiers.sh [--tree] [--staged] [--commits <rev-range>] [--show]
#   (no mode given = --tree)
#
# Exit status: 0 clean, 1 denylisted identifier found, 2 usage or setup error.
# Hits are reported as location + entry class only. --show also prints the
# matched text; never use --show where logs are public (CI).
set -euo pipefail

denylist="${SPP_DENYLIST:-$HOME/sppj/credit-card-private/denylist.txt}"
modes=()
range=""
show=0
while [ $# -gt 0 ]; do
  case "$1" in
    --tree) modes+=(tree) ;;
    --staged) modes+=(staged) ;;
    --commits) modes+=(commits); range="${2:?--commits needs a revision range}"; shift ;;
    --denylist) denylist="${2:?--denylist needs a path}"; shift ;;
    --show) show=1 ;;
    -h|--help) sed -n '2,22p' "$0"; exit 0 ;;
    *) echo "scan-identifiers: unknown argument $1" >&2; exit 2 ;;
  esac
  shift
done
[ ${#modes[@]} -eq 0 ] && modes=(tree)

if [ ! -r "$denylist" ]; then
  echo "scan-identifiers: denylist not readable: $denylist" >&2
  exit 2
fi
root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "scan-identifiers: not inside a git work tree" >&2; exit 2; }
cd "$root"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
sed -n 's/^F //p' "$denylist" > "$tmp/F"
sed -n 's/^R //p' "$denylist" > "$tmp/R"
sed -n 's/^I //p' "$denylist" > "$tmp/I"
if [ ! -s "$tmp/F" ] && [ ! -s "$tmp/R" ] && [ ! -s "$tmp/I" ]; then
  echo "scan-identifiers: denylist has no F/R/I entries: $denylist" >&2
  exit 2
fi

# Hits are counted in a file because grep_stream may run in a pipeline subshell.
: > "$tmp/hits"
# grep_stream LABEL: read text on stdin, report hits as LABEL:line [class]
grep_stream() {
  local label="$1" input
  input="$(mktemp "$tmp/in.XXXXXX")"
  cat > "$input"
  local cls opts
  for cls in F R I; do
    [ -s "$tmp/$cls" ] || continue
    case "$cls" in
      F) opts=(-n -o -I -w -F) ;;
      R) opts=(-n -o -I -w -E) ;;
      I) opts=(-n -o -I -i -E) ;;
    esac
    while IFS= read -r line; do
      [ -n "$line" ] || continue
      echo x >> "$tmp/hits"
      if [ "$show" -eq 1 ]; then
        echo "HIT $label:${line%%:*} [$cls] ${line#*:}"
      else
        echo "HIT $label:${line%%:*} [$cls]"
      fi
    done < <(grep "${opts[@]}" -f "$tmp/$cls" "$input" || true)
  done
  rm -f "$input"
}

for mode in "${modes[@]}"; do
  case "$mode" in
    tree)
      # file names, then file contents (tracked and untracked, not ignored)
      git ls-files -co --exclude-standard | grep_stream "<paths>"
      while IFS= read -r -d '' f; do
        [ -f "$f" ] || continue
        grep_stream "$f" < "$f"
      done < <(git ls-files -co --exclude-standard -z)
      ;;
    staged)
      git diff --cached --no-color -U0 | grep -E '^(\+|diff --git)' | grep -vE '^\+\+\+ ' | grep_stream "<staged>" || true
      ;;
    commits)
      for c in $(git rev-list "$range"); do
        {
          git show -s --format='%an <%ae>%n%cn <%ce>%n%B' "$c"
          git show --no-color --format= -U0 "$c" | grep -E '^(\+|diff --git)' | grep -vE '^\+\+\+ ' || true
        } | grep_stream "commit ${c:0:12}"
      done
      ;;
  esac
done

hits=$(wc -l < "$tmp/hits" | tr -d ' ')
if [ "$hits" -gt 0 ]; then
  echo "scan-identifiers: FAILED, $hits denylisted identifier hit(s)." >&2
  exit 1
fi
echo "scan-identifiers: clean (${modes[*]})."
