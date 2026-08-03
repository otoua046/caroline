#!/bin/sh
# Restores only to a dedicated localhost libpq service; it never places credentials in argv.
set -eu
umask 077

backup_dir=/home/sam/caroline-dashboard/backups
service=${PGSERVICE:-caroline_restore_test}
service_file=${PGSERVICEFILE:-/home/sam/caroline-dashboard/secrets/pg_service.conf}
pass_file=${PGPASSFILE:-/home/sam/caroline-dashboard/secrets/pgpass}
archive=
dry_run=false
while [ "$#" -gt 0 ]; do
  case "$1" in
    --archive) archive=${2:?missing archive}; shift 2 ;;
    --dry-run) dry_run=true; shift ;;
    *) echo "usage: $0 --archive /home/sam/caroline-dashboard/backups/supabase-<timestamp>.dump [--dry-run]" >&2; exit 64 ;;
  esac
done
[ -n "$archive" ] || { echo '--archive is required' >&2; exit 64; }
case "$archive" in "$backup_dir"/supabase-*.dump) ;; *) echo 'archive must be a controlled Supabase dump' >&2; exit 64 ;; esac
if "$dry_run"; then
  echo '+ require dedicated caroline_restore_test localhost libpq service; inventory then restore with a PG17-compatible client'
  exit 0
fi
[ -f "$archive" ] || { echo 'archive not found' >&2; exit 66; }
[ "$service" = caroline_restore_test ] || { echo 'PGSERVICE must be the dedicated caroline_restore_test service' >&2; exit 64; }
for file in "$service_file" "$pass_file"; do [ -r "$file" ] || { echo "protected libpq file is unreadable: $file" >&2; exit 1; }; done
case "$(stat -c %a "$pass_file")" in 400|600) ;; *) echo 'PGPASSFILE must be mode 0400 or 0600' >&2; exit 1 ;; esac
service_hosts=$(awk '
  $0 == "[caroline_restore_test]" { inside=1; next }
  inside && /^\[/ { exit }
  inside && /^[[:space:]]*host[[:space:]]*=/ { sub(/^[^=]*=/, ""); gsub(/^[[:space:]]+|[[:space:]]+$/, ""); print "host=" $0 }
  inside && /^[[:space:]]*hostaddr[[:space:]]*=/ { sub(/^[^=]*=/, ""); gsub(/^[[:space:]]+|[[:space:]]+$/, ""); print "hostaddr=" $0 }
' "$service_file")
restore_host=$(printf '%s\n' "$service_hosts" | sed -n 's/^host=//p' | sed -n '1p')
restore_hostaddr=$(printf '%s\n' "$service_hosts" | sed -n 's/^hostaddr=//p' | sed -n '1p')
case "$restore_host" in localhost|127.0.0.1) ;; *) echo 'restore-test service host must be localhost or 127.0.0.1' >&2; exit 1 ;; esac
case "$restore_hostaddr" in ''|127.0.0.1|::1) ;; *) echo 'restore-test service hostaddr must be local or absent' >&2; exit 1 ;; esac
export PGSERVICE="$service" PGSERVICEFILE="$service_file" PGPASSFILE="$pass_file"
major=$(pg_restore --version 2>/dev/null | sed -n 's/.* \([0-9][0-9]*\)\..*/\1/p' | sed -n '1p' || true)
if [ "$major" = 17 ]; then
  pg_restore --list "$archive" >/dev/null
  pg_restore --clean --if-exists --no-owner --no-privileges --dbname="service=$service" "$archive"
else
  docker run --rm --network host --read-only --cap-drop ALL --security-opt no-new-privileges \
    --tmpfs /tmp:rw,noexec,nosuid,size=32m \
    -e "PGSERVICE=$service" -e PGSERVICEFILE=/run/caroline/pg_service.conf -e PGPASSFILE=/run/caroline/pgpass \
    -v "$service_file:/run/caroline/pg_service.conf:ro" -v "$pass_file:/run/caroline/pgpass:ro" -v "$archive:/run/caroline/restore.dump:ro" \
    postgres:17.6-bookworm sh -ec 'pg_restore --list /run/caroline/restore.dump >/dev/null; pg_restore --clean --if-exists --no-owner --no-privileges --dbname="service=$PGSERVICE" /run/caroline/restore.dump'
fi
echo 'Supabase restore test passed against the dedicated local disposable database.'
