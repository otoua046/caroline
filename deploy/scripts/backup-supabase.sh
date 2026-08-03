#!/bin/sh
# Creates a PG17-compatible logical dump using a protected libpq service/passfile; no credential URL is ever argv.
set -eu
umask 077

backup_dir=/home/sam/caroline-dashboard/backups
service=${PGSERVICE:-caroline_supabase_backup}
service_file=${PGSERVICEFILE:-/home/sam/caroline-dashboard/secrets/pg_service.conf}
pass_file=${PGPASSFILE:-/home/sam/caroline-dashboard/secrets/pgpass}
dry_run=false
[ "${1:-}" = --dry-run ] && dry_run=true
if "$dry_run"; then
  echo "+ require protected libpq service/passfile; use pg_dump major 17 or hardened postgres:17.6-bookworm client; write custom dump mode 0600"
  exit 0
fi
[ "$service" = caroline_supabase_backup ] || { echo 'PGSERVICE must be the dedicated caroline_supabase_backup service' >&2; exit 64; }
for file in "$service_file" "$pass_file"; do [ -r "$file" ] || { echo "protected libpq file is unreadable: $file" >&2; exit 1; }; done
case "$(stat -c %a "$pass_file")" in 400|600) ;; *) echo 'PGPASSFILE must be mode 0400 or 0600' >&2; exit 1 ;; esac
export PGSERVICE="$service" PGSERVICEFILE="$service_file" PGPASSFILE="$pass_file"
install -d -m 0700 "$backup_dir"
timestamp=$(date -u +%Y%m%dT%H%M%SZ)
output="$backup_dir/supabase-$timestamp.dump"
tmp="$output.tmp"
major=$(pg_dump --version 2>/dev/null | sed -n 's/.* \([0-9][0-9]*\)\..*/\1/p' | sed -n '1p' || true)
if [ "$major" = 17 ]; then
  pg_dump --format=custom --no-owner --no-privileges --file "$tmp" --dbname="service=$service"
else
  docker run --rm --network host --read-only --cap-drop ALL --security-opt no-new-privileges \
    --tmpfs /tmp:rw,noexec,nosuid,size=32m \
    -e "PGSERVICE=$service" -e PGSERVICEFILE=/run/caroline/pg_service.conf -e PGPASSFILE=/run/caroline/pgpass \
    -v "$service_file:/run/caroline/pg_service.conf:ro" -v "$pass_file:/run/caroline/pgpass:ro" \
    postgres:17.6-bookworm pg_dump --format=custom --no-owner --no-privileges --dbname="service=$service" >"$tmp"
fi
chmod 0600 "$tmp"
mv "$tmp" "$output"
echo "Created logical Supabase dump $output"
