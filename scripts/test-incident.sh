#!/bin/bash
set -euo pipefail

NAMESPACE="dcsm-secure-storage"

if [ "$#" -lt 1 ]; then
  echo "Usage: $0 <FILENAME>"
  exit 1
fi

FILENAME="$1"

echo "[1/4] Baseline SHA-256 Check"
PRIMARY_HASH=$(kubectl exec -n "$NAMESPACE" storage-primary-0 -- sha256sum "/data/primary/${FILENAME}" | awk '{print $1}')
BACKUP_HASH=$(kubectl exec -n "$NAMESPACE" storage-backup-0 -- sha256sum "/data/backup/${FILENAME}" | awk '{print $1}')
echo "Primary: ${PRIMARY_HASH}"
echo "Backup : ${BACKUP_HASH}"

echo ""
echo "[2/4] Inject Tampering on Primary"
kubectl exec -n "$NAMESPACE" storage-primary-0 -- sh -c "echo 'TAMPERED_DATA' >> '/data/primary/${FILENAME}'"
TAMPERED_HASH=$(kubectl exec -n "$NAMESPACE" storage-primary-0 -- sha256sum "/data/primary/${FILENAME}" | awk '{print $1}')
echo "Primary (tampered): ${TAMPERED_HASH}"

echo ""
echo "[3/4] Trigger Download & Observe Alert"
echo "Download '${FILENAME}' via API Gateway, then check logs:"
echo "  kubectl logs -n ${NAMESPACE} deployment/api-gateway --tail=20"
read -rp "Press Enter to restore Primary from Backup..."

echo ""
echo "[4/4] Restore & Verify"
kubectl exec -n "$NAMESPACE" storage-backup-0 -- cat "/data/backup/${FILENAME}" | \
  kubectl exec -i -n "$NAMESPACE" storage-primary-0 -- sh -c "cat > '/data/primary/${FILENAME}'"

RESTORED_HASH=$(kubectl exec -n "$NAMESPACE" storage-primary-0 -- sha256sum "/data/primary/${FILENAME}" | awk '{print $1}')
echo "Primary (restored): ${RESTORED_HASH}"

if [ "$RESTORED_HASH" = "$BACKUP_HASH" ]; then
  echo "RECOVERY SUCCESSFUL"
else
  echo "RECOVERY FAILED"
  exit 1
fi
