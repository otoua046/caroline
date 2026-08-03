#!/bin/sh
# Run as sam on the VPS. Archives the Caroline data bind mount through the running container.
set -eu
umask 077

backup_dir=/home/sam/caroline-dashboard/backups
retention_days=${RETENTION_DAYS:-30}
dry_run=false
[ "${1:-}" = --dry-run ] && dry_run=true
case "$retention_days" in *[!0-9]*|'') echo 'RETENTION_DAYS must be a whole number' >&2; exit 64 ;; esac
timestamp=$(date -u +%Y%m%dT%H%M%SZ)
archive="$backup_dir/caroline-data-$timestamp.tar.gz"
config_archive="$backup_dir/caroline-config-$timestamp.tar.gz"
tmp_archive="$archive.tmp"
tmp_config="$config_archive.tmp"
if "$dry_run"; then
  echo "+ install -d -m 0700 $backup_dir"
  echo "+ stream /opt/data from container caroline to $archive (mode 0600)"
  echo "+ archive non-secret deployment configuration to $config_archive (mode 0600)"
  echo "+ remove only backup files older than $retention_days days in $backup_dir"
  exit 0
fi
install -d -m 0700 "$backup_dir"
docker inspect caroline >/dev/null
docker exec caroline tar -C /opt/data --numeric-owner -czf - . >"$tmp_archive"
chmod 0600 "$tmp_archive"
mv "$tmp_archive" "$archive"
tar -C / -czf "$tmp_config" \
  home/sam/caroline/docker-compose.yml \
  home/sam/caroline-dashboard/compose.production.yml \
  home/sam/caroline-dashboard/compose.caroline.override.yml 2>/dev/null || {
  rm -f "$tmp_config"
  echo 'configuration archive failed; data archive was retained' >&2
  exit 1
}
chmod 0600 "$tmp_config"
mv "$tmp_config" "$config_archive"
find "$backup_dir" -maxdepth 1 -type f \( -name 'caroline-data-*.tar.gz' -o -name 'caroline-config-*.tar.gz' \) -mtime "+$retention_days" -delete
printf '%s\n' "Created $archive and $config_archive"
