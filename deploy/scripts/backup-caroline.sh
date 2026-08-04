#!/bin/sh
# Run as sam on the VPS. Archives the Caroline data bind mount through the running container.
set -eu
umask 077

backup_dir=/home/sam/caroline-dashboard/backups
runtime_compose=/home/sam/caroline/docker-compose.yml
retention_days=${RETENTION_DAYS:-30}
dry_run=false
fixture_missing_dashboard=false
case "${1:-}" in
  --dry-run) dry_run=true ;;
  --fixture-missing-dashboard-config) fixture_missing_dashboard=true ;;
  '') ;;
  *) echo "usage: $0 [--dry-run|--fixture-missing-dashboard-config]" >&2; exit 64 ;;
esac
case "$retention_days" in *[!0-9]*|'') echo 'RETENTION_DAYS must be a whole number' >&2; exit 64 ;; esac
timestamp=$(date -u +%Y%m%dT%H%M%SZ)
archive="$backup_dir/caroline-data-$timestamp.tar.gz"
config_archive="$backup_dir/caroline-config-$timestamp.tar.gz"
tmp_archive="$archive.tmp"
tmp_config="$config_archive.tmp"
config_manifest="$backup_dir/caroline-config-$timestamp.manifest"
if "$fixture_missing_dashboard"; then
  fixture=$(mktemp -d /tmp/caroline-backup-fixture.XXXXXX)
  trap 'rm -rf "$fixture"' EXIT HUP INT TERM
  mkdir -p "$fixture/home/sam/caroline" "$fixture/home/sam/caroline-dashboard"
  : >"$fixture/home/sam/caroline/docker-compose.yml"
  config_archive="$fixture/config.tar.gz"
  config_manifest="$fixture/config.manifest"
  set -- home/sam/caroline/docker-compose.yml
  for path in home/sam/caroline-dashboard/compose.production.yml home/sam/caroline-dashboard/compose.caroline.override.yml; do
    [ -f "$fixture/$path" ] && set -- "$@" "$path"
  done
  [ "$#" -eq 1 ] && [ "$1" = home/sam/caroline/docker-compose.yml ]
  printf '%s\n' "$@" >"$config_manifest"
  tar -C "$fixture" -czf "$config_archive" "$@"
  tar -tzf "$config_archive" | grep -qx 'home/sam/caroline/docker-compose.yml'
  ! tar -tzf "$config_archive" | grep -q 'caroline-dashboard/compose\.'
  echo 'Fixture passed: required Caroline compose is archived while absent dashboard config paths are omitted.'
  exit 0
fi
if "$dry_run"; then
  echo "+ install -d -m 0700 $backup_dir"
  echo "+ stream /opt/data from container caroline to $archive (mode 0600)"
  echo "+ require /home/sam/caroline/docker-compose.yml; manifest/archive only existing non-secret dashboard configuration to $config_archive (mode 0600)"
  echo "+ remove only backup files older than $retention_days days in $backup_dir"
  exit 0
fi
[ -f "$runtime_compose" ] || { echo 'required Caroline compose file is missing; no backup was created' >&2; exit 1; }
install -d -m 0700 "$backup_dir"
docker inspect caroline >/dev/null
docker exec caroline tar -C /opt/data --numeric-owner -czf - . >"$tmp_archive"
chmod 0600 "$tmp_archive"
mv "$tmp_archive" "$archive"
tmp_manifest="$config_manifest.tmp"
: >"$tmp_manifest"
set --
for path in home/sam/caroline/docker-compose.yml home/sam/caroline-dashboard/compose.production.yml home/sam/caroline-dashboard/compose.caroline.override.yml; do
  if [ -f "/$path" ]; then
    printf '/%s\n' "$path" >>"$tmp_manifest"
    set -- "$@" "$path"
  fi
done
[ "$#" -gt 0 ] || { echo 'no validated configuration paths; data archive was retained' >&2; exit 1; }
tar -C / -czf "$tmp_config" "$@"
chmod 0600 "$tmp_config"
mv "$tmp_config" "$config_archive"
chmod 0600 "$tmp_manifest"
mv "$tmp_manifest" "$config_manifest"
find "$backup_dir" -maxdepth 1 -type f \( -name 'caroline-data-*.tar.gz' -o -name 'caroline-config-*.tar.gz' -o -name 'caroline-config-*.manifest' \) -mtime "+$retention_days" -delete
printf '%s\n' "Created $archive, $config_archive, and $config_manifest"
