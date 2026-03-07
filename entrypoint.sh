#!/bin/bash
set -Eeuo pipefail

required_dirs=(
  "$HOME/.claude"
  "$HOME/.cache"
  "$HOME/.gemini"
  "$HOME/.codex"
  "$HOME/.config"
  "$HOME/.local"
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
  ttyd_args=(
    --port "${TTYD_PORT:-7681}"
    --interface 0.0.0.0
    --max-clients "${TTYD_MAX_CLIENTS:-1}"
    --writable
  )

  if [ -n "${TTYD_AUTH_HEADER:-}" ]; then
    ttyd_args+=(--auth-header "${TTYD_AUTH_HEADER}")
  fi

  if [ "${TTYD_CHECK_ORIGIN:-false}" = "true" ]; then
    ttyd_args+=(--check-origin)
  fi

  exec /usr/local/bin/ttyd \
    "${ttyd_args[@]}" \
    /usr/local/bin/start-web-terminal.sh
fi

if [ "$#" -eq 0 ]; then
  set -- /bin/bash -il
fi

exec "$@"
