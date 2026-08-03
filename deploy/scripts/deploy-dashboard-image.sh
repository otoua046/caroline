#!/bin/sh
# Build locally/off-VPS, transfer an immutable image, then stage and validate deterministic VPS release files.
set -eu
umask 077

repo=/Users/samtouahri/Projects/caroline
dry_run=false
image_tag=
public_supabase_url=
public_supabase_key=
public_app_url=
while [ "$#" -gt 0 ]; do
  case "$1" in
    --image-tag) image_tag=${2:?missing image tag}; shift 2 ;;
    --public-supabase-url) public_supabase_url=${2:?missing publishable URL}; shift 2 ;;
    --public-supabase-key) public_supabase_key=${2:?missing publishable key}; shift 2 ;;
    --public-app-url) public_app_url=${2:?missing app URL}; shift 2 ;;
    --dry-run) dry_run=true; shift ;;
    *) echo "usage: $0 --image-tag tag --public-supabase-url URL --public-supabase-key KEY --public-app-url URL [--dry-run]" >&2; exit 64 ;;
  esac
done
[ -n "$image_tag" ] || { echo 'an immutable --image-tag is required' >&2; exit 64; }
[ -n "$public_supabase_url" ] && [ -n "$public_supabase_key" ] && [ -n "$public_app_url" ] || { echo 'all browser-public build values are required' >&2; exit 64; }
case "$image_tag" in *:latest|latest) echo 'refusing mutable latest image tag' >&2; exit 64 ;; esac
timestamp=$(date -u +%Y%m%dT%H%M%SZ)
if "$dry_run"; then
  printf '+ docker build --platform linux/amd64 with explicit non-secret NEXT_PUBLIC build values -f %s -t %s %s\n' "$repo/deploy/dashboard.Dockerfile" "$image_tag" "$repo"
  printf '+ docker save %s | ssh -l sam caroline docker load\n' "$image_tag"
  printf '+ stage release %s, back up stable compose files, validate candidate with server-only env, install stable files, docker compose up -d\n' "$timestamp"
  exit 0
fi
docker build --platform linux/amd64 \
  --build-arg "NEXT_PUBLIC_SUPABASE_URL=$public_supabase_url" \
  --build-arg "NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=$public_supabase_key" \
  --build-arg "NEXT_PUBLIC_APP_URL=$public_app_url" \
  --file "$repo/deploy/dashboard.Dockerfile" --tag "$image_tag" "$repo"
[ "$(docker image inspect --format '{{.Architecture}}/{{.Os}}' "$image_tag")" = amd64/linux ] || { echo 'built image is not linux/amd64; refusing transfer' >&2; exit 1; }
docker save "$image_tag" | ssh -l sam caroline docker load
ssh -l sam caroline "install -d -m 0700 /home/sam/caroline-dashboard/releases/$timestamp"
scp "$repo/deploy/compose.production.yml" "sam@caroline:/home/sam/caroline-dashboard/releases/$timestamp/compose.production.yml"
scp "$repo/deploy/compose.caroline.override.yml" "sam@caroline:/home/sam/caroline-dashboard/releases/$timestamp/compose.caroline.override.yml"
ssh -l sam caroline sh -s -- "$timestamp" "$image_tag" <<'REMOTE'
set -eu
umask 077
timestamp=$1
image_tag=$2
base=/home/sam/caroline-dashboard
release="$base/releases/$timestamp"
backup="$base/backups/deploy-$timestamp"
dashboard_env="$base/.env"
compose_live="$base/compose.production.yml"
override_live="$base/compose.caroline.override.yml"
[ -f "$dashboard_env" ] || { echo "missing server-only environment file: $dashboard_env" >&2; exit 1; }
install -d -m 0700 "$backup"
install -d -m 0700 "$base/state"
if [ -f "$compose_live" ]; then cp -a "$compose_live" "$backup/compose.production.yml"; fi
if [ -f "$override_live" ]; then cp -a "$override_live" "$backup/compose.caroline.override.yml"; fi
if [ -f "$dashboard_env" ]; then cp -a "$dashboard_env" "$backup/dashboard.env"; fi
# This bridge has no published listener. It is not --internal: Hermes and dashboard need outbound provider/Supabase access.
docker network inspect caroline-internal >/dev/null 2>&1 || docker network create caroline-internal >/dev/null
IMAGE_TAG="$image_tag" docker compose --env-file "$dashboard_env" -f "$release/compose.production.yml" config -q
docker compose -f /home/sam/caroline/docker-compose.yml -f "$release/compose.caroline.override.yml" config -q
install -m 0644 "$release/compose.production.yml" "$compose_live"
install -m 0644 "$release/compose.caroline.override.yml" "$override_live"
docker image inspect "$image_tag" --format '{{.Architecture}}/{{.Os}}' | grep -qx 'amd64/linux' || { echo 'loaded image is not linux/amd64; refusing start' >&2; exit 1; }
IMAGE_TAG="$image_tag" docker compose --env-file "$dashboard_env" -f "$compose_live" up -d
printf '%s\n' "Rollback: IMAGE_TAG=<previous immutable tag> docker compose --env-file $dashboard_env -f $backup/compose.production.yml up -d; restore $backup/compose.caroline.override.yml if needed." >"$backup/ROLLBACK.txt"
REMOTE
