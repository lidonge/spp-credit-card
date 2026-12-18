#!/usr/bin/env bash
set -euo pipefail
exec "$(dirname -- "${BASH_SOURCE[0]}")/sandbox-ctl.sh" "${1:-native}" reset
