#!/bin/sh
# Redeploys the custom app's latest commit into the already-bootstrapped staging bench container.
# Discards any local edits made directly inside the container - staging always mirrors the app repo.
# Usage: scripts/deploy-staging.sh
set -eu

: "${CUSTOM_APP_DIR_NAME:?CUSTOM_APP_DIR_NAME not set}"
: "${CUSTOM_APP_BRANCH:?CUSTOM_APP_BRANCH not set}"
: "${STAGING_SITE_NAME:?STAGING_SITE_NAME not set}"

COMPOSE="docker compose -p frappe-staging -f staging/docker-compose.yml"

$COMPOSE exec -T -w "/workspace/development/frappe-bench/apps/${CUSTOM_APP_DIR_NAME}" frappe \
  bash -lc "git fetch origin ${CUSTOM_APP_BRANCH} && git reset --hard origin/${CUSTOM_APP_BRANCH}"

$COMPOSE exec -T -w /workspace/development/frappe-bench frappe \
  bash -lc "bench --site ${STAGING_SITE_NAME} migrate"

$COMPOSE exec -T -w /workspace/development/frappe-bench frappe \
  bash -lc "pkill -f 'bench start' || true; sleep 2; nohup bench start >> ../bench-start.log 2>&1 &"