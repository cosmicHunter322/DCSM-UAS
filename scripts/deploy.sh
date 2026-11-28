#!/bin/bash
set -euo pipefail

if [ "$#" -lt 2 ]; then
  echo "Usage: $0 <MASTER_NODE_NAME> <WORKER_NODE_NAME>"
  exit 1
fi

MASTER_NODE="$1"
WORKER_NODE="$2"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"

kubectl label node "$MASTER_NODE" node-type=gateway-master --overwrite
kubectl label node "$WORKER_NODE" node-type=storage-worker --overwrite

kubectl apply -f "${ROOT_DIR}/k8s/namespace.yaml"
kubectl apply -f "${ROOT_DIR}/k8s/rbac.yaml"
kubectl apply -f "${ROOT_DIR}/storage/k8s/pvc.yaml"
kubectl apply -f "${ROOT_DIR}/storage/k8s/primary.yaml"
kubectl apply -f "${ROOT_DIR}/storage/k8s/backup.yaml"
kubectl apply -f "${ROOT_DIR}/api-gateway/k8s/deployment.yaml"
kubectl apply -f "${ROOT_DIR}/api-gateway/k8s/ingress.yaml"
kubectl apply -f "${ROOT_DIR}/k8s/network-policy.yaml"

kubectl rollout status statefulset/storage-primary -n dcsm-secure-storage --timeout=120s
kubectl rollout status statefulset/storage-backup -n dcsm-secure-storage --timeout=120s
kubectl rollout status deployment/api-gateway -n dcsm-secure-storage --timeout=120s

kubectl get nodes -o wide
kubectl get pods -n dcsm-secure-storage -o wide
