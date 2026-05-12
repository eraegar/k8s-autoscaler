#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IMAGE="${IMAGE:-k8s-autoscaler-web:1.0.0}"

if command -v minikube >/dev/null 2>&1 && minikube status >/dev/null 2>&1; then
  docker build -t "$IMAGE" "$ROOT_DIR/app"
  minikube image load "$IMAGE" --daemon=true --overwrite=true
else
  docker build -t "$IMAGE" "$ROOT_DIR/app"
fi
