#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="${NAMESPACE:-k8s-autoscaler}"
SERVICE="${SERVICE:-web}"
LOCAL_PORT="${LOCAL_PORT:-18080}"
DURATION_SECONDS="${DURATION_SECONDS:-300}"
CONCURRENCY="${CONCURRENCY:-12}"
BURN_MS="${BURN_MS:-750}"

kubectl -n "$NAMESPACE" port-forward "service/$SERVICE" "$LOCAL_PORT:80" >/tmp/k8s-autoscaler-port-forward.log 2>&1 &
PORT_FORWARD_PID="$!"
trap 'kill "$PORT_FORWARD_PID" >/dev/null 2>&1 || true' EXIT

sleep 3
END_AT=$((SECONDS + DURATION_SECONDS))

worker() {
  while [ "$SECONDS" -lt "$END_AT" ]; do
    curl -fsS "http://127.0.0.1:$LOCAL_PORT/burn?ms=$BURN_MS" >/dev/null || true
  done
}

for _ in $(seq 1 "$CONCURRENCY"); do
  worker &
done

wait
kubectl -n "$NAMESPACE" get hpa "$SERVICE"
kubectl -n "$NAMESPACE" get deployment "$SERVICE"
