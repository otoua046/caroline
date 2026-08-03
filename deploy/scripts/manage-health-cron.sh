#!/bin/sh
# Installs/removes only Caroline's marked user-crontab entry and preserves a timestamped crontab backup.
set -eu
umask 077

action=${1:-}
marker='# caroline-host-health'
script=/home/sam/caroline-dashboard/deploy/scripts/collect-host-health.sh
backup_dir=/home/sam/caroline-dashboard/backups/crontab
case "$action" in install|remove|--dry-run) ;; *) echo "usage: $0 install|remove|--dry-run" >&2; exit 64 ;; esac
if [ "$action" = --dry-run ]; then echo "+ back up sam crontab and $action only $marker"; exit 0; fi
install -d -m 0700 "$backup_dir"
timestamp=$(date -u +%Y%m%dT%H%M%SZ)
crontab -l 2>/dev/null >"$backup_dir/crontab-$timestamp" || :
chmod 0600 "$backup_dir/crontab-$timestamp"
current=$(mktemp /tmp/caroline-crontab.XXXXXX)
trap 'rm -f "$current"' EXIT HUP INT TERM
crontab -l 2>/dev/null | grep -Fv "$marker" >"$current" || :
if [ "$action" = install ]; then printf '%s\n' "*/5 * * * * $script $marker" >>"$current"; fi
crontab "$current"
