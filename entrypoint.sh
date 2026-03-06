#!/bin/bash
set -Eeuo pipefail

required_dirs=(
  "$HOME/.claude"
  "$HOME/.gemini"
  "$HOME/.codex"
  "$HOME/.config"
  "$HOME/.ssh"
  "/workspace"
)

ensure_dir() {
  local dir="$1"

  mkdir -p "$dir"

  if [ ! -d "$dir" ]; then
    echo "[entrypoint] Required path is not a directory: $dir" >&2
    exit 1
  fi

  if [ ! -w "$dir" ]; then
    echo "[entrypoint] Required path is not writable by $(id -un): $dir" >&2
    exit 1
  fi
}

for dir in "${required_dirs[@]}"; do
  ensure_dir "$dir"
done

chmod 700 "$HOME/.ssh" 2>/dev/null || true

echo ""
echo "  AI CLI Dev Container ready"
echo ""

if [ "${WEB_TERMINAL:-true}" = "true" ]; then
  echo "  Starting web terminal on port ${TTYD_PORT:-7681}"
  echo ""
  exec /usr/local/bin/ttyd \
    --port "${TTYD_PORT:-7681}" \
    --interface 0.0.0.0 \
    --auth-header "${TTYD_AUTH_HEADER:-Cf-Access-Authenticated-User-Email}" \
    --check-origin \
    --max-clients "${TTYD_MAX_CLIENTS:-1}" \
    --writable \
    --title-format "AI Dev - %H" \
    bash --login
fi

if [ "$#" -eq 0 ]; then
  set -- bash --login
fi

exec "$@"
