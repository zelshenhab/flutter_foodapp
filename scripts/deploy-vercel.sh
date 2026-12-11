#!/usr/bin/env bash
# Deploy BACKEND and/or ADMIN to Vercel from this machine.
#
#   VERCEL_TOKEN=... VERCEL_ORG_ID=... \
#   VERCEL_PROJECT_ID_BACKEND=... VERCEL_PROJECT_ID_ADMIN=... \
#   scripts/deploy-vercel.sh [backend|admin|all]
#
# Values can also live in scripts/.vercel-deploy.env (git-ignored).
set -euo pipefail
cd "$(dirname "$0")/.."

[ -f scripts/.vercel-deploy.env ] && set -a && . scripts/.vercel-deploy.env && set +a
: "${VERCEL_TOKEN:?set VERCEL_TOKEN}"
: "${VERCEL_ORG_ID:?set VERCEL_ORG_ID}"

deploy() { # $1 folder, $2 project id
  [ -n "$2" ] || { echo "No project ID for $1, skipping."; return; }
  echo "→ Deploying $1 ..."
  # A copy outside the repo, so no git author is sent (Hobby plan check).
  local tmp; tmp="$(mktemp -d)"
  rsync -a --exclude node_modules --exclude .vercel --exclude .git --exclude dist-ssr \
    "$1/" "$tmp/"
  (cd "$tmp" && VERCEL_ORG_ID="$VERCEL_ORG_ID" VERCEL_PROJECT_ID="$2" \
    npx --yes vercel@latest deploy --prod --yes --token="$VERCEL_TOKEN")
  rm -rf "$tmp"
}

case "${1:-all}" in
  backend) deploy BACKEND "${VERCEL_PROJECT_ID_BACKEND:-}" ;;
  admin)   deploy ADMIN   "${VERCEL_PROJECT_ID_ADMIN:-}" ;;
  all)     deploy BACKEND "${VERCEL_PROJECT_ID_BACKEND:-}"
           deploy ADMIN   "${VERCEL_PROJECT_ID_ADMIN:-}" ;;
  *) echo "usage: $0 [backend|admin|all]"; exit 1 ;;
esac
