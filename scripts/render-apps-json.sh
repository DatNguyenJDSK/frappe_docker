#!/bin/sh
# Renders apps.json.template into apps.json using CI-provided env vars.
# Never commit the rendered apps.json - it contains the private app token.
set -eu

: "${CUSTOM_APP_HOST:?CUSTOM_APP_HOST not set}"
: "${CUSTOM_APP_PATH:?CUSTOM_APP_PATH not set}"
: "${CUSTOM_APP_BRANCH:?CUSTOM_APP_BRANCH not set}"
: "${CUSTOM_APP_TOKEN:?CUSTOM_APP_TOKEN not set}"

envsubst '${CUSTOM_APP_HOST} ${CUSTOM_APP_PATH} ${CUSTOM_APP_BRANCH} ${CUSTOM_APP_TOKEN}' \
  < apps.json.template > apps.json

# restrict access since the file briefly holds a plaintext token
chmod 600 apps.json
