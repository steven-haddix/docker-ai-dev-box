#!/bin/bash
set -Eeuo pipefail

workspace="${WORKSPACE:-/workspace}"
session_name="${TTYD_SESSION_NAME:-devbox}"
browser_cmd="${TTYD_FILE_BROWSER_CMD:-ranger ${workspace}}"

create_session() {
  tmux start-server
  tmux set-option -g mouse on
  tmux set-option -g history-limit 50000
  tmux set-option -g default-terminal "xterm-256color"

  tmux new-session -d -s "${session_name}" -n dev -c "${workspace}" /bin/bash -il
  tmux split-window -h -t "${session_name}:dev" -c "${workspace}" "/bin/bash -il -c '${browser_cmd}; exec /bin/bash -il'"
  tmux select-layout -t "${session_name}:dev" main-vertical
  tmux resize-pane -t "${session_name}:dev.0" -x 48
  tmux select-pane -t "${session_name}:dev.0"
}

if ! tmux has-session -t "${session_name}" 2>/dev/null; then
  create_session
fi

exec tmux attach-session -t "${session_name}"
