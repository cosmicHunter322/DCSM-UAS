#!/bin/bash
set -euo pipefail

NAMESPACE="dcsm-secure-storage"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CERTS_DIR="$(dirname "$SCRIPT_DIR")/certs"

if [ ! -f "${CERTS_DIR}/ca.crt" ] || [ ! -f "${CERTS_DIR}/server.crt" ] || [ ! -f "${CERTS_DIR}/server.key" ]; then
  echo "Missing ca.crt, server.crt, or server.key in ${CERTS_DIR}"
  exit 1
fi

JWT_KEY=$(openssl rand -hex 32)
FLASK_KEY=$(openssl rand -hex 32)

read -rsp "Admin password (kosong = auto-generate): " ADMIN_PASS
echo ""
[ -z "$ADMIN_PASS" ] && ADMIN_PASS=$(openssl rand -hex 8) && echo "Admin password: ${ADMIN_PASS}"

read -rsp "Staff password (kosong = auto-generate): " STAFF_PASS
echo ""
[ -z "$STAFF_PASS" ] && STAFF_PASS=$(openssl rand -hex 8) && echo "Staff password: ${STAFF_PASS}"

read -rsp "Public password (kosong = auto-generate): " PUBLIC_PASS
echo ""
[ -z "$PUBLIC_PASS" ] && PUBLIC_PASS=$(openssl rand -hex 8) && echo "Public password: ${PUBLIC_PASS}"

kubectl create secret generic tls-certs-secret \
  --namespace="$NAMESPACE" \
  --from-file=ca.crt="${CERTS_DIR}/ca.crt" \
  --from-file=server.crt="${CERTS_DIR}/server.crt" \
  --from-file=server.key="${CERTS_DIR}/server.key" \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl create secret generic auth-secrets \
  --namespace="$NAMESPACE" \
  --from-literal=jwt_secret_key="$JWT_KEY" \
  --from-literal=flask_secret_key="$FLASK_KEY" \
  --from-literal=admin_password="$ADMIN_PASS" \
  --from-literal=staff_password="$STAFF_PASS" \
  --from-literal=public_password="$PUBLIC_PASS" \
  --dry-run=client -o yaml | kubectl apply -f -

echo "Secrets applied to ${NAMESPACE}."
