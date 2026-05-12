#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="${NAMESPACE:-k8s-autoscaler}"

while true; do
  date
  kubectl -n "$NAMESPACE" get hpa
  kubectl -n "$NAMESPACE" get deployment web
  kubectl -n "$NAMESPACE" get pods -o wide
  kubectl top pods -n "$NAMESPACE" || true
  kubectl top nodes || true
  sleep 15
done
