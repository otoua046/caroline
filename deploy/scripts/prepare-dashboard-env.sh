#!/bin/sh
# Creates a server-only onboarding template once. It never creates a usable secret or overwrites an existing file.
set -eu
umask 077

env_file=/home/sam/caroline-dashboard/.env
dry_run=false
[ "${1:-}" = --dry-run ] && dry_run=true
if "$dry_run"; then
  echo "+ create $env_file mode 0600 only if absent, with PENDING server-secret placeholders"
  exit 0
fi
if [ -e "$env_file" ]; then
  echo "refusing to overwrite existing $env_file" >&2
  exit 1
fi
install -d -m 0700 /home/sam/caroline-dashboard
tmp=$(mktemp /tmp/caroline-dashboard-env.XXXXXX)
trap 'rm -f "$tmp"' EXIT HUP INT TERM
printf '%s\n' \
  'HERMES_API_URL=http://caroline:8642' \
  'HERMES_API_KEY=PENDING_SERVER_SECRET' \
  'SUPABASE_SECRET_KEY=PENDING_SERVER_SECRET' \
  'CAROLINE_HEALTH_SNAPSHOT_PATH=/app/state/host-health.json' \
  'NEXT_PUBLIC_APP_URL=https://dashboard.caroline.itsai.solutions' >"$tmp"
install -m 0600 "$tmp" "$env_file"
echo "Created $env_file. An authorized operator must replace PENDING values without committing or printing them."
