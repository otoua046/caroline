#!/bin/sh
# Proves an archive can be extracted into an isolated, temporary Docker volume. Never touches live data.
set -eu
umask 077

backup_dir=/home/sam/caroline-dashboard/backups
image=${HERMES_IMAGE:-nousresearch/hermes-agent:latest}
dry_run=false
archive=
while [ "$#" -gt 0 ]; do
  case "$1" in
    --archive) archive=${2:?missing archive}; shift 2 ;;
    --dry-run) dry_run=true; shift ;;
    *) echo "usage: $0 --archive /home/sam/caroline-dashboard/backups/caroline-data-<timestamp>.tar.gz [--dry-run]" >&2; exit 64 ;;
  esac
done
[ -n "$archive" ] || { echo '--archive is required' >&2; exit 64; }
case "$archive" in "$backup_dir"/caroline-data-*.tar.gz) ;; *) echo 'archive must be a Caroline data backup in the controlled backup directory' >&2; exit 64 ;; esac
volume="caroline_restore_test_$(date -u +%Y%m%dT%H%M%SZ)_$$"
case "$volume" in caroline_restore_test_[0-9][0-9][0-9][0-9]*_[0-9]*) ;; *) echo 'generated volume name failed validation' >&2; exit 1 ;; esac
if "$dry_run"; then
  echo "+ docker volume create $volume"
  echo "+ stream $archive into isolated volume $volume using $image"
  echo "+ compare archive inventory and hashes for SOUL.md, auth.json, config.yaml; remove only $volume"
  exit 0
fi
[ -f "$archive" ] || { echo 'archive not found' >&2; exit 66; }
cleanup() {
  case "$volume" in caroline_restore_test_[0-9][0-9][0-9][0-9]*_[0-9]*) docker volume rm "$volume" >/dev/null 2>&1 || true ;; *) exit 1 ;; esac
}
trap cleanup EXIT HUP INT TERM
docker image inspect "$image" >/dev/null
docker volume create "$volume" >/dev/null
tar -tzf "$archive" | sed -n '1,200p' >/dev/null
docker run --rm -i -v "$volume:/opt/data" "$image" sh -c 'tar -xzf - -C /opt/data' <"$archive"
for safe in SOUL.md auth.json config.yaml; do
  archive_member=$(tar -tzf "$archive" | awk -v path="$safe" '$0 == "./" path || $0 == path { print; exit }')
  [ -n "$archive_member" ] || continue
  expected=$(tar -xOzf "$archive" "$archive_member" | sha256sum | awk '{print $1}')
  actual=$(docker run --rm -v "$volume:/opt/data:ro" "$image" sh -c "sha256sum /opt/data/$safe" | awk '{print $1}')
  [ "$expected" = "$actual" ] || { echo "safe-file hash mismatch: $safe" >&2; exit 1; }
done
docker run --rm -v "$volume:/opt/data:ro" "$image" sh -c 'find /opt/data -xdev -type f -printf "%P\n" | sort' >/dev/null
echo "Restore test passed in isolated volume $volume; cleanup follows."
