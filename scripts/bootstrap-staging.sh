#!/bin/sh
# One-time staging bootstrap: brings up the mutable bench container stack and
# initializes bench + site + apps inside it (mirrors devcontainer-example).
# Usage: scripts/bootstrap-staging.sh
set -eu

: "${STAGING_WORKSPACE_DIR:?STAGING_WORKSPACE_DIR not set}"
: "${STAGING_SITE_NAME:?STAGING_SITE_NAME not set}"
: "${FRAPPE_BRANCH:?FRAPPE_BRANCH not set}"

mkdir -p "${STAGING_WORKSPACE_DIR}"
cp development/installer.py "${STAGING_WORKSPACE_DIR}/installer.py"
sh ./scripts/render-apps-json.sh
cp apps.json "${STAGING_WORKSPACE_DIR}/apps.json"

COMPOSE="docker compose -p frappe-staging -f staging/docker-compose.yml"

$COMPOSE up -d

# frappe-bench is only initialized once; re-running installer.py is a no-op if it already exists
$COMPOSE exec -T -w /workspace/development frappe \
  python3 installer.py --apps-json apps.json --site-name "${STAGING_SITE_NAME}" --frappe-branch "${FRAPPE_BRANCH}"

$COMPOSE exec -d -w /workspace/development/frappe-bench frappe \
  bash -lc "nohup bench start >> ../bench-start.log 2>&1 &"