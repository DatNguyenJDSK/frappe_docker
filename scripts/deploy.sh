#!/bin/sh
# Deploys the built image to a target environment.
# Assumes the GitLab Runner executes on the deploy server itself (Docker executor
# talking to the host's Docker daemon), so compose runs in place - no SSH hop.
# Usage: scripts/deploy.sh <staging|production>
# Required env vars: PROJECT_NAME, ENV_FILE, IMAGE_TAG
# (CI_REGISTRY, CI_REGISTRY_IMAGE, CI_REGISTRY_USER, CI_JOB_TOKEN are provided by GitLab CI)
set -eu

ENVIRONMENT="${1:?usage: deploy.sh <staging|production>}"

: "${PROJECT_NAME:?PROJECT_NAME not set}"
: "${ENV_FILE:?ENV_FILE not set}"
: "${CI_REGISTRY:?CI_REGISTRY not set}"
: "${CI_REGISTRY_IMAGE:?CI_REGISTRY_IMAGE not set}"
: "${CI_REGISTRY_USER:?CI_REGISTRY_USER not set}"
: "${CI_JOB_TOKEN:?CI_JOB_TOKEN not set}"
: "${IMAGE_TAG:?IMAGE_TAG not set}"

# ENV_FILE lives outside the git checkout (e.g. /opt/frappe-<env>/.env) and holds secrets
COMPOSE_FILES="-f compose.yaml -f overrides/compose.mariadb.yaml -f overrides/compose.redis.yaml -f overrides/compose.https.yaml -f overrides/compose.migrator.yaml"

echo "Deploying ${CI_REGISTRY_IMAGE}:${IMAGE_TAG} to ${ENVIRONMENT} (project ${PROJECT_NAME})"

echo "${CI_JOB_TOKEN}" | docker login "${CI_REGISTRY}" -u "${CI_REGISTRY_USER}" --password-stdin

export CUSTOM_IMAGE="${CI_REGISTRY_IMAGE}"
export CUSTOM_TAG="${IMAGE_TAG}"

docker compose --env-file "${ENV_FILE}" -p "${PROJECT_NAME}" ${COMPOSE_FILES} pull
docker compose --env-file "${ENV_FILE}" -p "${PROJECT_NAME}" ${COMPOSE_FILES} up -d
docker image prune -f
