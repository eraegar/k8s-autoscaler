#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

kubectl apply -k "$ROOT_DIR/k8s/metrics-server"
kubectl -n kube-system rollout status deployment/metrics-server --timeout=180s

kubectl apply -k "$ROOT_DIR/k8s/base"
kubectl -n k8s-autoscaler rollout status deployment/web --timeout=180s

kubectl apply -k "$ROOT_DIR/k8s/autoscaler"

kubectl -n k8s-autoscaler get deployment,service,hpa,pdb,configmap
