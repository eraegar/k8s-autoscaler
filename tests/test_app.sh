#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PORT="${PORT:-18081}"
PYTHON_BIN="${PYTHON_BIN:-}"

if [ -z "$PYTHON_BIN" ]; then
  if command -v python3 >/dev/null 2>&1; then
    PYTHON_BIN="python3"
  else
    PYTHON_BIN="python"
  fi
fi

PORT="$PORT" "$PYTHON_BIN" "$ROOT_DIR/app/server.py" &
SERVER_PID="$!"
trap 'kill "$SERVER_PID" >/dev/null 2>&1 || true' EXIT

sleep 1
curl -fsS "http://127.0.0.1:$PORT/healthz" | grep -q '"status":"ok"'
curl -fsS "http://127.0.0.1:$PORT/readyz" | grep -q '"status":"ok"'
curl -fsS "http://127.0.0.1:$PORT/burn?ms=25" | grep -q '"status":"burned"'
