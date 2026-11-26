#!/bin/bash
# Starts the bundled DentalDesk server, then the desktop window.
# User data lives under $XDG_DATA_HOME/dentaldesk (or ~/.local/share/dentaldesk).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}/dentaldesk"
JAVA="$ROOT/jre/bin/java"
JAR="$ROOT/backend/dentaldesk.jar"
CLIENT="$ROOT/client/dentaldesk"
PORT=8082
PID_FILE="$DATA/backend.pid"
LOG_DIR="$DATA/logs"

if [[ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]]; then
  echo "DentalDesk needs a graphical desktop session." >&2
  exit 1
fi

mkdir -p "$DATA/uploads/attachments" "$LOG_DIR"

port_open() {
  echo >/dev/tcp/127.0.0.1/"$PORT"
}

started=0
if ! port_open >/dev/null 2>&1; then
  (
    cd "$DATA"
    exec "$JAVA" -jar "$JAR" \
      --server.port="$PORT" \
      --spring.datasource.url="jdbc:sqlite:${DATA}/dentaldesk.db" \
      --dentaldesk.storage.attachment-dir="${DATA}/uploads/attachments"
  ) >"$LOG_DIR/backend.log" 2>&1 &
  echo $! >"$PID_FILE"
  started=1
  ready=0
  for _ in $(seq 1 90); do
    if port_open >/dev/null 2>&1; then
      ready=1
      break
    fi
    sleep 0.5
  done
  if [[ "$ready" != 1 ]]; then
    echo "DentalDesk server did not start. See $LOG_DIR/backend.log" >&2
    if [[ -f "$PID_FILE" ]]; then
      kill "$(cat "$PID_FILE")" >/dev/null 2>&1 || true
      rm -f "$PID_FILE"
    fi
    exit 1
  fi
fi

cleanup() {
  if [[ "$started" == 1 && -f "$PID_FILE" ]]; then
    kill "$(cat "$PID_FILE")" >/dev/null 2>&1 || true
    rm -f "$PID_FILE"
  fi
}
trap cleanup EXIT

# Run the window in this process so the EXIT trap stops the server we started.
# `exec` would replace the shell and skip that cleanup.
status=0
"$CLIENT" || status=$?
exit "$status"
