#!/bin/bash
set -euo pipefail

NAMESPACE="dcsm-secure-storage"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"

echo "[1/5] Nodes & Pod Spread"
kubectl get nodes -o wide
kubectl get pods -n "$NAMESPACE" -o wide

echo ""
echo "[2/5] RBAC Least Privilege Check"
echo -n "sa-storage-primary create pods: "
kubectl auth can-i create pods --as="system:serviceaccount:${NAMESPACE}:sa-storage-primary" -n "$NAMESPACE" || true
echo -n "sa-api-gateway get secrets: "
kubectl auth can-i get secrets --as="system:serviceaccount:${NAMESPACE}:sa-api-gateway" -n "$NAMESPACE" || true
echo -n "sa-api-gateway list services: "
kubectl auth can-i list services --as="system:serviceaccount:${NAMESPACE}:sa-api-gateway" -n "$NAMESPACE" || true

echo ""
echo "[3/5] NetworkPolicy Isolation Check"
kubectl run netpol-tester --rm -i --restart=Never -n "$NAMESPACE" \
  --image=busybox:1.36 \
  --overrides='{"spec":{"securityContext":{"runAsNonRoot":true,"runAsUser":10001,"seccompProfile":{"type":"RuntimeDefault"}},"containers":[{"name":"netpol-tester","image":"busybox:1.36","command":["sh","-c","nc -zv -w 3 svc-storage-primary 50052 && echo UNEXPECTED_ALLOW || echo BLOCKED_BY_NETPOL"],"securityContext":{"allowPrivilegeEscalation":false,"capabilities":{"drop":["ALL"]}}}]}}' || true

echo ""
echo "[4/5] Pod Non-Root Check"
kubectl exec -n "$NAMESPACE" deployment/api-gateway -- id
kubectl exec -n "$NAMESPACE" storage-primary-0 -- id
kubectl exec -n "$NAMESPACE" storage-backup-0 -- id

echo ""
echo "[5/5] Credential Scan on Kubernetes Manifests"
grep -rnE "password:|secret_key:|BEGIN (RSA |EC )?PRIVATE KEY" \
  "${ROOT_DIR}/k8s" "${ROOT_DIR}/api-gateway/k8s" "${ROOT_DIR}/storage/k8s" \
  || echo "CLEAN: No plaintext credentials in Kubernetes manifests."
