#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"

python_ok() {
  [[ -n "${1:-}" && -x "${1:-}" ]] && "$1" -c 'import sys; raise SystemExit(0 if sys.version_info >= (3, 11) else 1)' 2>/dev/null
}

PY=""
for candidate in \
  "$ROOT/.venv/bin/python" \
  "/opt/homebrew/bin/python3" \
  "/usr/local/bin/python3" \
  "$(command -v python3 2>/dev/null || true)" \
  "/usr/bin/python3"; do
  if python_ok "$candidate"; then
    PY="$candidate"
    break
  fi
done

if [[ -z "$PY" ]]; then
  echo "No Python 3.11+ interpreter found for metac_bot.py" >&2
  exit 1
fi

exec "$PY" "$ROOT/metac_bot.py" "$@"
