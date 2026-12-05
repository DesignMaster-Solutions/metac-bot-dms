#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
PLIST="$HOME/Library/LaunchAgents/com.designmastersolutions.metac-bot.plist"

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

[[ -n "$PY" ]] || { echo "No Python 3.11+ interpreter found"; exit 1; }
[[ -f "$ROOT/run_launchd.sh" ]] || { echo "Missing run_launchd.sh"; exit 1; }

if [[ "${1:-}" != "--print" ]]; then
  [[ -f "$HOME/.config/clauditor/metaculus_token" ]] || { echo "Missing human-provided Metaculus token; nothing installed"; exit 1; }
fi
"$PY" - "$ROOT" "$PLIST" "${1:-}" <<'PY'
import os, pathlib, plistlib, sys
root, target, mode = sys.argv[1:]
data = {
    'Label': 'com.designmastersolutions.metac-bot',
    'ProgramArguments': ['/bin/bash', root+'/run_launchd.sh'],
    'WorkingDirectory': root,
    'StartInterval': 1200,
    'EnvironmentVariables': {'PATH': os.environ['PATH'], 'HOME': str(pathlib.Path.home()),
        **{k:os.environ[k] for k in ('CODEX_HOME','CLAUDE_CONFIG_DIR') if k in os.environ}},
    'StandardOutPath': root+'/runtime/launchd.out.log',
    'StandardErrorPath': root+'/runtime/launchd.err.log',
}
if mode == '--print':
    print(plistlib.dumps(data).decode())
else:
    token=pathlib.Path.home()/'.config/clauditor/metaculus_token'
    if token.stat().st_mode & 0o077: raise SystemExit('Token must have mode 600')
    pathlib.Path(root+'/runtime').mkdir(exist_ok=True)
    pathlib.Path(target).parent.mkdir(parents=True,exist_ok=True)
    pathlib.Path(target).write_bytes(plistlib.dumps(data))
PY
if [[ "${1:-}" != "--print" ]]; then
  launchctl bootout "gui/$(id -u)/com.designmastersolutions.metac-bot" 2>/dev/null || true
  launchctl bootstrap "gui/$(id -u)" "$PLIST"
  echo "Installed 20-minute interval job (no KeepAlive); next run within 20 minutes."
fi
