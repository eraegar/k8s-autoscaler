#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

kubectl kustomize "$ROOT_DIR/k8s/base" > "$TMP_DIR/base.yaml"
kubectl kustomize "$ROOT_DIR/k8s/metrics-server" > "$TMP_DIR/metrics-server.yaml"
kubectl kustomize "$ROOT_DIR/k8s/autoscaler" > "$TMP_DIR/autoscaler.yaml"
kubectl kustomize "$ROOT_DIR/k8s/loadtest" > "$TMP_DIR/loadtest.yaml"
kubectl kustomize "$ROOT_DIR/k8s/node-scale-test" > "$TMP_DIR/node-scale-test.yaml"

kubectl apply --dry-run=client --validate=false -f "$TMP_DIR/base.yaml"
kubectl apply --dry-run=client --validate=false -f "$TMP_DIR/metrics-server.yaml"
kubectl apply --dry-run=client --validate=false -f "$TMP_DIR/autoscaler.yaml"
kubectl apply --dry-run=client --validate=false -f "$TMP_DIR/loadtest.yaml"
kubectl apply --dry-run=client --validate=false -f "$TMP_DIR/node-scale-test.yaml"
