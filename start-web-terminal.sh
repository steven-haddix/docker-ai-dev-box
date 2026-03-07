#!/bin/bash
set -Eeuo pipefail

workspace="${WORKSPACE:-/workspace}"
session_name="${TTYD_SESSION_NAME:-devbox}"
browser_cmd="${TTYD_FILE_BROWSER_CMD:-ranger ${workspace}}"
tmux_mouse="${TTYD_TMUX_MOUSE:-on}"

bootstrap_session() {
  tmux new-session -d -s "${session_name}" -n dev -c "${workspace}" /bin/bash -il 2>/dev/null || true
  tmux has-session -t "${session_name}" 2>/dev/null

  tmux set-option -t "${session_name}" mouse "${tmux_mouse}" >/dev/null 2>&1 || true
  tmux set-option -t "${session_name}" history-limit 50000 >/dev/null 2>&1 || true
  tmux set-option -t "${session_name}" default-terminal "xterm-256color" >/dev/null 2>&1 || true

  pane_count="$(tmux display-message -p -t "${session_name}:dev" '#{window_panes}' 2>/dev/null || echo 0)"
  if [ "${pane_count}" -lt 2 ]; then
    tmux split-window -h -l 40 -t "${session_name}:dev" -c "${workspace}" "/bin/bash -il -c '${browser_cmd}; exec /bin/bash -il'"
    tmux select-pane -t "${session_name}:dev.0" >/dev/null 2>&1 || true
  fi
}

if command -v tmux >/dev/null 2>&1 && bootstrap_session; then
  exec tmux attach-session -t "${session_name}"
fi

exec /bin/bash -il
