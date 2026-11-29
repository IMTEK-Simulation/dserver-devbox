#!/usr/bin/env bash
# Install Node dependencies for the JS client and the webapp.
# Replaces the steps baked into compose/webapp/Dockerfile.
#
# The webapp depends on dserver-client from npm. For development, the stack
# links the local dserver-client-js checkout in its place (as npm does for a
# file: dependency), so changes to the client reach the webapp after
# 'npm run build' in dserver-client-js (or 'npm run dev' there, which rebuilds
# on every change).
set -o errexit
set -o pipefail
set -o nounset

ROOT="${DEVBOX_PROJECT_ROOT:?DEVBOX_PROJECT_ROOT not set}"

echo "==> Building dserver-client-js..."
cd "$ROOT/dserver-client-js"
npm install
npm run build

echo "==> Installing dserver-webapp dependencies..."
cd "$ROOT/dserver-webapp/dserver-webapp"
# Exactly the versions of the committed lock file, as in CI; unlike
# 'npm install', this never rewrites package-lock.json (e.g. in the format of
# a different npm version).
npm ci

echo "==> Linking the local dserver-client-js into the webapp..."
# A symbolic link in node_modules only: package.json and package-lock.json
# keep the npm version.
rm -rf node_modules/dserver-client
ln -s ../../../dserver-client-js node_modules/dserver-client

echo "==> Node dependencies installed."
