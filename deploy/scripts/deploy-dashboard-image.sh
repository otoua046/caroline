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
fixture_rollback=false
while [ "$#" -gt 0 ]; do
  case "$1" in
    --image-tag) image_tag=${2:?missing image tag}; shift 2 ;;
    --public-supabase-url) public_supabase_url=${2:?missing publishable URL}; shift 2 ;;
    --public-supabase-key) public_supabase_key=${2:?missing publishable key}; shift 2 ;;
    --public-app-url) public_app_url=${2:?missing app URL}; shift 2 ;;
    --dry-run) dry_run=true; shift ;;
    --fixture-rollback) fixture_rollback=true; shift ;;
    *) echo "usage: $0 --image-tag tag --public-supabase-url URL --public-supabase-key KEY --public-app-url URL [--dry-run|--fixture-rollback]" >&2; exit 64 ;;
  esac
done
if "$fixture_rollback"; then
  rollback_line=$(grep -n 'cat >"\$backup/rollback-dashboard-release.sh"' "$repo/deploy/scripts/deploy-dashboard-image.sh" | sed -n '1s/:.*//p')
  mutation_line=$(grep -n 'mutation_started=true' "$repo/deploy/scripts/deploy-dashboard-image.sh" | sed -n '1s/:.*//p')
  health_line=$(grep -n 'Dashboard deployment passed health check' "$repo/deploy/scripts/deploy-dashboard-image.sh" | sed -n '1s/:.*//p')
  [ -n "$rollback_line" ] && [ -n "$mutation_line" ] && [ -n "$health_line" ]
  [ "$rollback_line" -lt "$mutation_line" ] && [ "$mutation_line" -lt "$health_line" ]
  grep -Fq 'compose.production.yml.existed' "$repo/deploy/scripts/deploy-dashboard-image.sh"
  grep -Fq 'dashboard.was-running' "$repo/deploy/scripts/deploy-dashboard-image.sh"
  grep -Fq 'did not become healthy within 60 seconds' "$repo/deploy/scripts/deploy-dashboard-image.sh"
  echo 'Fixture passed: rollback evidence predates mutation and covers first deploy, prior dashboard state, and bounded health failure.'
  exit 0
fi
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
runtime_compose=/home/sam/caroline/docker-compose.yml
network=caroline-internal
[ -f "$dashboard_env" ] || { echo "missing server-only environment file: $dashboard_env" >&2; exit 1; }
install -d -m 0700 "$backup"
install -d -m 0700 "$base/state"
if [ -f "$compose_live" ]; then cp -a "$compose_live" "$backup/compose.production.yml"; : >"$backup/compose.production.yml.existed"; fi
if [ -f "$override_live" ]; then cp -a "$override_live" "$backup/compose.caroline.override.yml"; : >"$backup/compose.caroline.override.yml.existed"; fi
# The deployment never changes this server-only file. The protected copy is rollback
# evidence only, and cp -a preserves its restrictive mode and ownership.
cp -a "$dashboard_env" "$backup/dashboard.env"
if docker network inspect "$network" >/dev/null 2>&1; then : >"$backup/$network.existed"; fi
old_dashboard=$(docker ps -q --filter 'label=com.docker.compose.service=dashboard' | sed -n '1p')
if [ -n "$old_dashboard" ]; then
  docker inspect --format '{{.Config.Image}}' "$old_dashboard" >"$backup/dashboard.previous-image"
  : >"$backup/dashboard.was-running"
fi
# This bridge has no published listener. It is not --internal: Hermes and dashboard need outbound provider/Supabase access.
IMAGE_TAG="$image_tag" docker compose --env-file "$dashboard_env" -f "$release/compose.production.yml" config -q
docker compose -f "$runtime_compose" -f "$release/compose.caroline.override.yml" config -q
cat >"$backup/rollback-dashboard-release.sh" <<ROLLBACK
#!/bin/sh
set -eu
umask 077
base=$base
backup=$backup
dashboard_env=$dashboard_env
compose_live=$compose_live
override_live=$override_live
runtime_compose=$runtime_compose
network=$network
new_image=$image_tag
# Remove only the dashboard service started by this release. Images are retained.
if [ -f "\$compose_live" ]; then
  IMAGE_TAG="\$new_image" docker compose --env-file "\$dashboard_env" -f "\$compose_live" rm -sf dashboard
fi
if [ -f "\$backup/compose.production.yml.existed" ]; then
  cp -a "\$backup/compose.production.yml" "\$compose_live"
else
  rm -f "\$compose_live"
fi
if [ -f "\$backup/compose.caroline.override.yml.existed" ]; then
  cp -a "\$backup/compose.caroline.override.yml" "\$override_live"
  docker compose -f "\$runtime_compose" -f "\$override_live" up -d --no-deps caroline
else
  rm -f "\$override_live"
  docker compose -f "\$runtime_compose" up -d --no-deps caroline
fi
if [ -f "\$backup/dashboard.was-running" ]; then
  old_image=\$(cat "\$backup/dashboard.previous-image")
  [ -n "\$old_image" ] || { echo 'missing previous dashboard image evidence' >&2; exit 1; }
  IMAGE_TAG="\$old_image" docker compose --env-file "\$dashboard_env" -f "\$compose_live" up -d dashboard
fi
if [ ! -f "\$backup/$network.existed" ]; then docker network rm "\$network" >/dev/null; fi
ROLLBACK
chmod 0700 "$backup/rollback-dashboard-release.sh"
printf '%s\n' "Rollback command: $backup/rollback-dashboard-release.sh" >"$backup/ROLLBACK.txt"
mutation_started=false
on_exit() {
  result=$?
  if [ "$result" -ne 0 ] && [ "$mutation_started" = true ]; then
    echo "Dashboard deployment failed after mutation. Rollback retained: $backup/rollback-dashboard-release.sh" >&2
  fi
  exit "$result"
}
trap on_exit EXIT HUP INT TERM
mutation_started=true
docker network inspect "$network" >/dev/null 2>&1 || docker network create "$network" >/dev/null
install -m 0644 "$release/compose.production.yml" "$compose_live"
install -m 0644 "$release/compose.caroline.override.yml" "$override_live"
docker image inspect "$image_tag" --format '{{.Architecture}}/{{.Os}}' | grep -qx 'amd64/linux' || { echo 'loaded image is not linux/amd64; refusing start' >&2; exit 1; }
IMAGE_TAG="$image_tag" docker compose --env-file "$dashboard_env" -f "$compose_live" up -d
attempt=0
while [ "$attempt" -lt 30 ]; do
  dashboard_id=$(IMAGE_TAG="$image_tag" docker compose --env-file "$dashboard_env" -f "$compose_live" ps -q dashboard)
  if [ -n "$dashboard_id" ] && [ "$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' "$dashboard_id")" = healthy ]; then
    echo "Dashboard deployment passed health check. Rollback retained: $backup/rollback-dashboard-release.sh"
    exit 0
  fi
  attempt=$((attempt + 1))
  sleep 2
done
echo "Dashboard did not become healthy within 60 seconds. Rollback retained: $backup/rollback-dashboard-release.sh" >&2
exit 1
REMOTE
