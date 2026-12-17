#!/usr/bin/env bash
set -euo pipefail

HOST_REGISTRY="${HOST_REGISTRY:?Set HOST_REGISTRY to the host IP and registry port, e.g. 192.168.2.1:5000}"
TAG="${TAG:-1.0.0}"

sudo mkdir -p /etc/docker
printf '{\n  "insecure-registries": ["%s"]\n}\n' "$HOST_REGISTRY" | sudo tee /etc/docker/daemon.json >/dev/null
sudo systemctl restart docker

docker pull "${HOST_REGISTRY}/ssed-frontend:${TAG}"
docker pull "${HOST_REGISTRY}/ssed-backend:${TAG}"

docker rm -f ssed-postgres ssed-redis ssed-backend ssed-frontend 2>/dev/null || true
docker network rm ssed-vm-net 2>/dev/null || true
docker network create ssed-vm-net

docker run -d --name ssed-postgres --network ssed-vm-net --restart unless-stopped \
  -e POSTGRES_DB=taskflow \
  -e POSTGRES_USER=taskflow_user \
  -e POSTGRES_PASSWORD=change_this_db_password \
  -v "$(pwd)/backend/db/init.sql:/docker-entrypoint-initdb.d/init.sql:ro" \
  postgres:16-alpine

docker run -d --name ssed-redis --network ssed-vm-net --restart unless-stopped \
  redis:7-alpine

docker run -d --name ssed-backend --network ssed-vm-net --restart unless-stopped \
  --network-alias backend \
  -e PORT=3000 \
  -e DATABASE_URL=postgresql://taskflow_user:change_this_db_password@ssed-postgres:5432/taskflow \
  -e REDIS_URL=redis://ssed-redis:6379 \
  -e JWT_SECRET=replace_with_a_long_random_secret \
  "${HOST_REGISTRY}/ssed-backend:${TAG}"

docker run -d --name ssed-frontend --network ssed-vm-net --restart unless-stopped \
  -p 80:80 \
  "${HOST_REGISTRY}/ssed-frontend:${TAG}"

sudo ufw allow OpenSSH
sudo ufw allow 80/tcp
sudo ufw --force enable
