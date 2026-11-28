# DCSM-UAS PawangHujan
Kelompok Tenki no ko:
- Steven Hans Fielo (160424179)
- Made Putra Girinatha (160424176)
- Aldy Yudiyanto Chandra (160424151)

## Struktur Repository

- `api-gateway/`: Flask API Gateway (`app.py`, `app_mtls.py`, `security.py`, `storage_manager.py`, `Dockerfile`, serta manifest `api-gateway/k8s/`)
- `storage/`: gRPC Storage Server (`storage_server.py`, `storage.proto`, `Dockerfile`, serta manifest `storage/k8s/` untuk PVC, Primary, dan Backup)
- `k8s/`: Manifest bersama level cluster (`namespace.yaml`, `rbac.yaml`, `network-policy.yaml`)
- `scripts/`: Skrip build, setup secret, deploy, uji kontrol keamanan, dan simulasi insiden
- `certs/`: Konfigurasi SAN dan sertifikat publik (private key dikecualikan lewat `.gitignore`)
