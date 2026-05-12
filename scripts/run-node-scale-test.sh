#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ITERATIONS="${ITERATIONS:-20}"
INTERVAL="${INTERVAL:-15}"

kubectl apply -k "$ROOT_DIR/k8s/node-scale-test"
kubectl -n k8s-autoscaler rollout status deployment/capacity-burst --timeout=30s || true

SCAN_INTERVAL_SECONDS="$INTERVAL" MAX_ITERATIONS="$ITERATIONS" "$ROOT_DIR/scripts/node-autoscaler.sh"

kubectl get nodes
kubectl -n k8s-autoscaler get pods -o wide
