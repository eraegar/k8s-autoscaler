#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

kubectl -n k8s-autoscaler delete job web-load-generator --ignore-not-found
kubectl apply -k "$ROOT_DIR/k8s/loadtest"
kubectl -n k8s-autoscaler wait --for=condition=complete job/web-load-generator --timeout=900s
kubectl -n k8s-autoscaler get hpa web
kubectl -n k8s-autoscaler get deployment web
