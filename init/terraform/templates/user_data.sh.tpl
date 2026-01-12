#!/bin/bash
set -euo pipefail

REPO_URL="${git_repository}"
BRANCH="${git_branch}"
APP_DIR="/opt/${project_slug}"
COMPOSE_FILE="init/docker-compose.yml"

echo "[init] Updating base packages"
apt-get update -y
apt-get install -y docker.io docker-compose-plugin git
systemctl enable docker
systemctl start docker

mkdir -p "${APP_DIR}"

if [ ! -d "${APP_DIR}/.git" ]; then
  echo "[init] Cloning repository ${REPO_URL}"
  git clone "${REPO_URL}" "${APP_DIR}"
fi

cd "${APP_DIR}"
git fetch --all --tags
git checkout "${BRANCH}"
git pull origin "${BRANCH}" || true

mkdir -p init/env

cat <<"EOF_BACKEND" > init/env/backend.env
${backend_env}
EOF_BACKEND

cat <<"EOF_FRONTEND" > init/env/frontend.env
${frontend_env}
EOF_FRONTEND

echo "[init] Applying docker-compose stack"
docker compose -f "${COMPOSE_FILE}" down || true
docker compose -f "${COMPOSE_FILE}" up -d --build

echo "[init] Completed bootstrap"
