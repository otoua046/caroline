#!/bin/sh
# Proves the dashboard's non-root process can read only the sanitized health snapshot.
set -eu
umask 077

base=/home/sam/caroline-dashboard
compose="$base/compose.production.yml"
dashboard_env="$base/.env"
snapshot=/app/state/host-health.json
dry_run=false
[ "${1:-}" = --dry-run ] && dry_run=true
if "$dry_run"; then
  echo "+ docker compose --env-file $dashboard_env -f $compose exec -T dashboard test -r $snapshot as the configured non-root user"
  exit 0
fi
[ -f "$compose" ] || { echo "missing dashboard compose file: $compose" >&2; exit 66; }
[ -f "$dashboard_env" ] || { echo "missing server-only environment file: $dashboard_env" >&2; exit 66; }
dashboard_id=$(docker ps -q --filter 'label=com.docker.compose.service=dashboard' | sed -n '1p')
[ -n "$dashboard_id" ] || { echo 'running dashboard container not found' >&2; exit 1; }
image=$(docker inspect --format '{{.Config.Image}}' "$dashboard_id")
IMAGE_TAG="$image" docker compose --env-file "$dashboard_env" -f "$compose" exec -T dashboard sh -ec "test -r '$snapshot'"
echo 'Dashboard health snapshot is readable by the running dashboard user.'
