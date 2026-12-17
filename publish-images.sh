#!/usr/bin/env bash
set -euo pipefail

TAG="${TAG:-1.0.0}"
REGISTRY="${REGISTRY:-localhost:5000}"

docker build -t "${REGISTRY}/ssed-frontend:${TAG}" ./frontend
docker build -t "${REGISTRY}/ssed-backend:${TAG}" ./backend
docker push "${REGISTRY}/ssed-frontend:${TAG}"
docker push "${REGISTRY}/ssed-backend:${TAG}"
