#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"

docker build -t dcsm-gateway:v1 "${ROOT_DIR}/api-gateway"
docker build -t dcsm-storage:v1 "${ROOT_DIR}/storage"

mkdir -p "${ROOT_DIR}/dist"
docker save dcsm-gateway:v1 -o "${ROOT_DIR}/dist/dcsm-gateway-v1.tar"
docker save dcsm-storage:v1 -o "${ROOT_DIR}/dist/dcsm-storage-v1.tar"

sudo k3s ctr images import "${ROOT_DIR}/dist/dcsm-gateway-v1.tar"
sudo k3s ctr images import "${ROOT_DIR}/dist/dcsm-storage-v1.tar"

echo "Build and K3s image import done."
