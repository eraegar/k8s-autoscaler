#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="${NAMESPACE:-k8s-autoscaler}"
CONFIGMAP_NAME="${CONFIGMAP_NAME:-node-autoscaler-config}"
MIN_NODES="${MIN_NODES:-}"
MAX_NODES="${MAX_NODES:-}"
SCAN_INTERVAL_SECONDS="${SCAN_INTERVAL_SECONDS:-}"
SCALE_UP_COOLDOWN_SECONDS="${SCALE_UP_COOLDOWN_SECONDS:-}"
SCALE_DOWN_COOLDOWN_SECONDS="${SCALE_DOWN_COOLDOWN_SECONDS:-}"
EMPTY_NODE_GRACE_SECONDS="${EMPTY_NODE_GRACE_SECONDS:-}"
MAX_ITERATIONS="${MAX_ITERATIONS:-0}"
DRY_RUN="${DRY_RUN:-false}"

require_command() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "missing command: $1" >&2
    exit 1
  }
}

config_value() {
  local key="$1"
  kubectl -n "$NAMESPACE" get configmap "$CONFIGMAP_NAME" -o "jsonpath={.data.$key}" 2>/dev/null || true
}

load_config() {
  if kubectl -n "$NAMESPACE" get configmap "$CONFIGMAP_NAME" >/dev/null 2>&1; then
    MIN_NODES="${MIN_NODES:-$(config_value minNodes)}"
    MAX_NODES="${MAX_NODES:-$(config_value maxNodes)}"
    SCAN_INTERVAL_SECONDS="${SCAN_INTERVAL_SECONDS:-$(config_value scanIntervalSeconds)}"
    SCALE_UP_COOLDOWN_SECONDS="${SCALE_UP_COOLDOWN_SECONDS:-$(config_value scaleUpCooldownSeconds)}"
    SCALE_DOWN_COOLDOWN_SECONDS="${SCALE_DOWN_COOLDOWN_SECONDS:-$(config_value scaleDownCooldownSeconds)}"
    EMPTY_NODE_GRACE_SECONDS="${EMPTY_NODE_GRACE_SECONDS:-$(config_value emptyNodeGraceSeconds)}"
  fi

  MIN_NODES="${MIN_NODES:-2}"
  MAX_NODES="${MAX_NODES:-4}"
  SCAN_INTERVAL_SECONDS="${SCAN_INTERVAL_SECONDS:-20}"
  SCALE_UP_COOLDOWN_SECONDS="${SCALE_UP_COOLDOWN_SECONDS:-90}"
  SCALE_DOWN_COOLDOWN_SECONDS="${SCALE_DOWN_COOLDOWN_SECONDS:-300}"
  EMPTY_NODE_GRACE_SECONDS="${EMPTY_NODE_GRACE_SECONDS:-300}"
}

node_count() {
  kubectl get nodes --no-headers 2>/dev/null | wc -l
}

unschedulable_pending_count() {
  kubectl get pods -A --field-selector=status.phase=Pending \
    -o jsonpath='{range .items[*]}{.metadata.namespace}/{.metadata.name}{" "}{range .status.conditions[*]}{.reason}{" "}{end}{"\n"}{end}' \
    | awk '/Unschedulable/{count++} END{print count+0}'
}

worker_nodes() {
  kubectl get nodes \
    -o custom-columns=NAME:.metadata.name,CONTROL:.metadata.labels.node-role\\.kubernetes\\.io/control-plane \
    --no-headers \
    | awk '$2 == "<none>" {print $1}'
}

non_daemon_workload_count() {
  local node="$1"
  kubectl get pods -A --field-selector="spec.nodeName=$node" \
    -o jsonpath='{range .items[*]}{.metadata.namespace}{" "}{.metadata.name}{" "}{.status.phase}{" "}{.metadata.ownerReferences[0].kind}{"\n"}{end}' \
    | awk '$3 != "Succeeded" && $3 != "Failed" && $4 != "DaemonSet" && $1 != "kube-system" {count++} END{print count+0}'
}

scale_up() {
  echo "scale-up: adding one minikube worker node"
  if [ "$DRY_RUN" = "true" ]; then
    return
  fi
  minikube node add
}

scale_down() {
  local node="$1"
  echo "scale-down: deleting empty node $node"
  if [ "$DRY_RUN" = "true" ]; then
    return
  fi
  minikube node delete "$node"
}

require_command kubectl
require_command minikube
load_config

declare -A EMPTY_SINCE
last_scale_up=0
last_scale_down=0
iteration=0

echo "node-autoscaler: namespace=$NAMESPACE min=$MIN_NODES max=$MAX_NODES interval=${SCAN_INTERVAL_SECONDS}s dryRun=$DRY_RUN"

while true; do
  iteration=$((iteration + 1))
  now="$(date +%s)"
  nodes="$(node_count)"
  pending="$(unschedulable_pending_count)"

  echo "tick=$iteration nodes=$nodes unschedulablePending=$pending"

  if [ "$pending" -gt 0 ] && [ "$nodes" -lt "$MAX_NODES" ] && [ $((now - last_scale_up)) -ge "$SCALE_UP_COOLDOWN_SECONDS" ]; then
    scale_up
    last_scale_up="$now"
  fi

  if [ "$pending" -eq 0 ] && [ "$nodes" -gt "$MIN_NODES" ] && [ $((now - last_scale_down)) -ge "$SCALE_DOWN_COOLDOWN_SECONDS" ]; then
    while read -r node; do
      [ -n "$node" ] || continue
      workloads="$(non_daemon_workload_count "$node")"
      if [ "$workloads" -eq 0 ]; then
        EMPTY_SINCE["$node"]="${EMPTY_SINCE[$node]:-$now}"
        empty_for=$((now - EMPTY_SINCE[$node]))
        echo "candidate=$node emptyFor=${empty_for}s"
        if [ "$empty_for" -ge "$EMPTY_NODE_GRACE_SECONDS" ]; then
          scale_down "$node"
          last_scale_down="$now"
          unset 'EMPTY_SINCE[$node]'
          break
        fi
      else
        unset 'EMPTY_SINCE[$node]' || true
      fi
    done < <(worker_nodes)
  fi

  if [ "$MAX_ITERATIONS" -gt 0 ] && [ "$iteration" -ge "$MAX_ITERATIONS" ]; then
    exit 0
  fi

  sleep "$SCAN_INTERVAL_SECONDS"
done
