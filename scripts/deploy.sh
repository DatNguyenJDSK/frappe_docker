#!/bin/sh
# Deploys the built image to a target environment over SSH.
# Usage: scripts/deploy.sh <staging|production>
# Required env vars: SERVER_HOST, SERVER_USER, PROJECT_DIR, IMAGE_TAG
# (CI_REGISTRY, CI_REGISTRY_IMAGE, CI_REGISTRY_USER, CI_JOB_TOKEN are provided by GitLab CI)
set -eu

ENVIRONMENT="${1:?usage: deploy.sh <staging|production>}"

: "${SERVER_HOST:?SERVER_HOST not set}"
: "${SERVER_USER:?SERVER_USER not set}"
: "${PROJECT_DIR:?PROJECT_DIR not set}"
: "${CI_REGISTRY:?CI_REGISTRY not set}"
: "${CI_REGISTRY_IMAGE:?CI_REGISTRY_IMAGE not set}"
: "${CI_REGISTRY_USER:?CI_REGISTRY_USER not set}"
: "${CI_JOB_TOKEN:?CI_JOB_TOKEN not set}"
: "${IMAGE_TAG:?IMAGE_TAG not set}"

REMOTE="${SERVER_USER}@${SERVER_HOST}"
# server keeps its own .env (secrets); the .env file itself is never touched by this script
COMPOSE_FILES="-f compose.yaml -f overrides/compose.mariadb.yaml -f overrides/compose.redis.yaml -f overrides/compose.https.yaml -f overrides/compose.migrator.yaml"

echo "Deploying ${CI_REGISTRY_IMAGE}:${IMAGE_TAG} to ${ENVIRONMENT} (${REMOTE}:${PROJECT_DIR})"

# only sync the files the stack needs to run, nothing that holds secrets
rsync -az --delete compose.yaml overrides "${REMOTE}:${PROJECT_DIR}/"

ssh "${REMOTE}" bash -s <<EOF
set -eu
cd "${PROJECT_DIR}"
echo "${CI_JOB_TOKEN}" | docker login "${CI_REGISTRY}" -u "${CI_REGISTRY_USER}" --password-stdin
export CUSTOM_IMAGE="${CI_REGISTRY_IMAGE}"
export CUSTOM_TAG="${IMAGE_TAG}"
docker compose --env-file .env ${COMPOSE_FILES} pull
docker compose --env-file .env ${COMPOSE_FILES} up -d
docker image prune -f
EOF
