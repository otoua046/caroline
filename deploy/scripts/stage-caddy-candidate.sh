#!/bin/sh
# Stages and validates only; root installation remains an explicit operator action.
set -eu
umask 077

repo=/Users/samtouahri/Projects/caroline
dry_run=false
[ "${1:-}" = --dry-run ] && dry_run=true
if "$dry_run"; then
  echo '+ scp deploy/Caddyfile.dashboard.candidate to /home/sam/caroline-dashboard/releases/<UTC timestamp>/'
  echo '+ caddy adapt and caddy validate on the staged file; print the required sudo install/reload and rollback commands'
  exit 0
fi
timestamp=$(date -u +%Y%m%dT%H%M%SZ)
remote_file="/home/sam/caroline-dashboard/releases/$timestamp/Caddyfile.dashboard.candidate"
ssh -l sam caroline "install -d -m 0700 /home/sam/caroline-dashboard/releases/$timestamp"
scp "$repo/deploy/Caddyfile.dashboard.candidate" "sam@caroline:$remote_file"
ssh -l sam caroline sh -s -- "$remote_file" "$timestamp" <<'REMOTE'
set -eu
candidate=$1
timestamp=$2
caddy adapt --config "$candidate" --adapter caddyfile >/dev/null
caddy validate --config "$candidate" --adapter caddyfile
echo "OPERATOR INSTALL: sudo cp -a /etc/caddy/Caddyfile /etc/caddy/Caddyfile.caroline-backup-$timestamp && sudo install -o root -g root -m 0644 $candidate /etc/caddy/Caddyfile && sudo caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile && sudo systemctl reload caddy"
echo "ROLLBACK: sudo install -o root -g root -m 0644 /etc/caddy/Caddyfile.caroline-backup-$timestamp /etc/caddy/Caddyfile && sudo systemctl reload caddy"
REMOTE
