# Operations runbook

Use `collect-host-health.sh` as `sam` to atomically write sanitized component-level state to `/home/sam/caroline-dashboard/state/host-health.json`. It does not capture logs, payloads, environment variables, or secrets. Use `manage-health-cron.sh install` or `remove`; it backs up and modifies only its marked user-crontab entry.

The stable schema is version `1`: `collected_at`; `caroline` (`state`, `exit_code`, `finished_at`, `oom_killed`, `restart_count`, `error_present`); `telegram.state`; `backup` (`state`, `latest_archive`, `latest_backup_at`, `age_seconds`); numeric `disk` bytes/used percentage; numeric `memory` bytes; and CPU one/five/fifteen-minute load. `status` is a collector compatibility indicator only; the dashboard must show/map each component separately and treat stale/missing snapshots as unavailable. Public HTTPS/Caddy checks are made from the dashboard application, not faked by this host-only collector.

For runtime releases, inspect first, take timestamped `cp -a` backups, validate compose and Hermes configuration, restart only after candidates exist, then require capability proof. For dashboard releases, build off-host, load the immutable image, validate compose, and keep rollback release copies. Test backup restores routinely in an isolated volume.

For Supabase, use only the dedicated protected libpq services (`caroline_supabase_backup` and localhost-only `caroline_restore_test`), never credential URLs in command arguments. The logical dump covers PostgreSQL only; private Storage objects require the separately approved procedure described in [backup and restore](backup-restore.md).

If Caddy is needed, validate the staged candidate with both `caddy adapt` and `caddy validate`, then ask the root-capable operator to run the exact command printed by the staging script.
