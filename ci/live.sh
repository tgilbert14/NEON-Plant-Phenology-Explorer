#!/usr/bin/env bash
# After a push to the watched branch, wait until Connect serves this commit.
# The first page carries <meta name="neon-app-revision"> with the md5 of
# manifest.json (REVISION_META in ci/app.conf). ci/live-assets.mjs waits until
# that value is this commit's, then compares every www/ file Connect serves
# with the checksum in manifest.json and checks the page title. Then
# scripts/post_deploy_smoke.sh checks the app's ready marker and the GitHub
# Pages landing, as post-deploy.yml did.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
sleep "${LIVE_FIRST_WAIT:-45}"
# About 16 minutes of polling, so both steps fit in the step's 50 minutes.
LIVE_MAX_ATTEMPTS="${LIVE_MAX_ATTEMPTS:-25}" node ci/live-assets.mjs
SMOKE_MAX_ATTEMPTS="${SMOKE_MAX_ATTEMPTS:-9}" SMOKE_SLEEP_BASE="${SMOKE_SLEEP_BASE:-20}" \
  bash scripts/post_deploy_smoke.sh \
  "Connect Cloud app=$CONNECT_URL" \
  "GitHub Pages landing=$COVER_URL"
