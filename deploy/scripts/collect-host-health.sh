#!/bin/sh
# Run as sam on the VPS. It emits a sanitized, component-level snapshot; never logs, payloads, or environment values.
set -eu
umask 077

state_dir=/home/sam/caroline-dashboard/state
output="$state_dir/host-health.json"
dry_run=false
[ "${1:-}" = --dry-run ] && dry_run=true
if "$dry_run"; then
  echo "+ collect sanitized Caroline/Telegram/backup/disk/memory/CPU/restart state into $output atomically"
  exit 0
fi
# The snapshot contains only sanitized component status. It is deliberately readable
# by the dashboard's unprivileged UID through the read-only bind mount; the temporary
# file remains private until its atomic replacement is complete.
install -d -m 0755 "$state_dir"
tmp="$state_dir/.host-health.$$.tmp"
container_state=$(docker inspect --format '{{.State.Status}}' caroline 2>/dev/null || printf unknown)
exit_code=$(docker inspect --format '{{.State.ExitCode}}' caroline 2>/dev/null || printf -1)
finished_at=$(docker inspect --format '{{.State.FinishedAt}}' caroline 2>/dev/null || printf unknown)
oom_killed=$(docker inspect --format '{{.State.OOMKilled}}' caroline 2>/dev/null || printf unknown)
restart_count=$(docker inspect --format '{{.RestartCount}}' caroline 2>/dev/null || printf -1)
error_present=$(docker inspect --format '{{if .State.Error}}true{{else}}false{{end}}' caroline 2>/dev/null || printf unknown)
# Compose-generated names vary, so use the service label rather than guessing a
# container name. A missing dashboard is reported as unknown before first deploy.
dashboard_id=$(docker ps -q --filter 'label=com.docker.compose.service=dashboard' | sed -n '1p')
if [ -n "$dashboard_id" ]; then
  dashboard_state=$(docker inspect --format '{{.State.Status}}' "$dashboard_id" 2>/dev/null || printf unknown)
  dashboard_exit_code=$(docker inspect --format '{{.State.ExitCode}}' "$dashboard_id" 2>/dev/null || printf -1)
  dashboard_finished_at=$(docker inspect --format '{{.State.FinishedAt}}' "$dashboard_id" 2>/dev/null || printf unknown)
  dashboard_oom_killed=$(docker inspect --format '{{.State.OOMKilled}}' "$dashboard_id" 2>/dev/null || printf unknown)
  dashboard_restart_count=$(docker inspect --format '{{.RestartCount}}' "$dashboard_id" 2>/dev/null || printf -1)
  dashboard_error_present=$(docker inspect --format '{{if .State.Error}}true{{else}}false{{end}}' "$dashboard_id" 2>/dev/null || printf unknown)
else
  dashboard_state=unknown dashboard_exit_code=-1 dashboard_finished_at=unknown dashboard_oom_killed=unknown dashboard_restart_count=-1 dashboard_error_present=unknown
fi
telegram_state=$(docker exec caroline node -e '
const fs=require("fs"); let s="unknown";
try { const x=JSON.parse(fs.readFileSync("/opt/data/gateway_state.json","utf8")); const t=x.telegram || x.gateways?.telegram; if (t) s=t.connected === true ? "connected" : t.connected === false ? "disconnected" : "unknown"; } catch (_) {}
process.stdout.write(s);
' 2>/dev/null || printf unknown)
disk=$(df -Pk /home/sam/caroline-dashboard | awk 'NR==2 {gsub("%", "", $5); print $5, $4 * 1024, $2 * 1024}')
memory=$(free -b | awk '/Mem:/ {print $3, $2}')
cpu=$(awk '{print $1, $2, $3}' /proc/loadavg)
latest_backup=$(find /home/sam/caroline-dashboard/backups -maxdepth 1 -type f -name 'caroline-data-*.tar.gz' -printf '%T@ %f\n' 2>/dev/null | sort -nr | awk 'NR==1 {print $1, $2}')
python3 - "$tmp" "$container_state" "$exit_code" "$finished_at" "$oom_killed" "$restart_count" "$error_present" "$dashboard_state" "$dashboard_exit_code" "$dashboard_finished_at" "$dashboard_oom_killed" "$dashboard_restart_count" "$dashboard_error_present" "$telegram_state" "$disk" "$memory" "$cpu" "$latest_backup" <<'PY'
import json, os, sys, time
def split(value, count, fallback):
    parts = value.split()
    return (parts + fallback)[:count]
container_state, exit_code, finished_at, oom_killed, restart_count, error_present = sys.argv[2:8]
dashboard_state, dashboard_exit_code, dashboard_finished_at, dashboard_oom_killed, dashboard_restart_count, dashboard_error_present = sys.argv[8:14]
telegram = sys.argv[14]
disk_used, disk_available, disk_total = split(sys.argv[15], 3, ["-1", "-1", "-1"])
memory_used, memory_total = split(sys.argv[16], 2, ["-1", "-1"])
load1, load5, load15 = split(sys.argv[17], 3, ["-1", "-1", "-1"])
backup_mtime, backup_name = split(sys.argv[18], 2, ["", ""])
now = time.time()
try:
    backup_age = max(0, int(now - float(backup_mtime)))
    backup_at = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(float(backup_mtime)))
except (TypeError, ValueError):
    backup_age, backup_at = None, None
container_ok = container_state == "running"
backup_state = "fresh" if backup_age is not None and backup_age <= 36 * 3600 else ("stale" if backup_age is not None else "missing")
data = {
  "schema_version": 1,
  "collected_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(now)),
  "status": "ok" if container_ok else "degraded",
  "caroline": {"state": container_state, "exit_code": int(exit_code) if exit_code.lstrip("-").isdigit() else None, "finished_at": finished_at if finished_at != "unknown" else None, "oom_killed": oom_killed == "true", "restart_count": int(restart_count) if restart_count.lstrip("-").isdigit() else None, "error_present": error_present == "true"},
  "dashboard": {"state": dashboard_state, "exit_code": int(dashboard_exit_code) if dashboard_exit_code.lstrip("-").isdigit() else None, "finished_at": dashboard_finished_at if dashboard_finished_at != "unknown" else None, "oom_killed": dashboard_oom_killed == "true", "restart_count": int(dashboard_restart_count) if dashboard_restart_count.lstrip("-").isdigit() else None, "error_present": dashboard_error_present == "true"},
  "telegram": {"state": telegram},
  "backup": {"state": backup_state, "latest_archive": backup_name or None, "latest_backup_at": backup_at, "age_seconds": backup_age},
  "disk": {"used_percent": int(disk_used) if disk_used.lstrip("-").isdigit() else None, "available_bytes": int(disk_available), "total_bytes": int(disk_total)},
  "memory": {"used_bytes": int(memory_used), "total_bytes": int(memory_total)},
  "cpu": {"load_1": float(load1), "load_5": float(load5), "load_15": float(load15)},
}
with open(sys.argv[1], "w", encoding="utf-8") as handle:
    json.dump(data, handle, separators=(",", ":"), sort_keys=True)
    handle.write("\n")
os.chmod(sys.argv[1], 0o644)
PY
mv "$tmp" "$output"
