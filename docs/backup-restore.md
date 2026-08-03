# Backup and restore

Run `deploy/scripts/backup-caroline.sh --dry-run` first, then run it as `sam` on the VPS. It creates mode-0700 backup storage and mode-0600 streamed `/opt/data` and deployment-config archives without emitting contents. `RETENTION_DAYS` controls retention.

Run an isolated proof with `restore-test-caroline.sh --archive /home/sam/caroline-dashboard/backups/caroline-data-<timestamp>.tar.gz`. It creates a uniquely named temporary volume, restores using the existing Hermes image, compares safe-file hashes/inventory, and removes only that generated volume. It never restores over `/home/sam/caroline-data`.

Supabase recovery is forward migrations plus confirmation of hosted backups/PITR. `supabase db reset` proves schema restoration locally; it is not evidence of a production-data backup.

For an independent logical database backup, an authorized operator provisions a protected mode-0600 libpq service/passfile pair and runs `backup-supabase.sh`; no credential URL is committed, logged, or passed in process arguments. The script requires PostgreSQL client major 17, falling back only to a hardened `postgres:17.6-bookworm` client container. `restore-test-supabase.sh` accepts only a controlled dump and the dedicated `caroline_restore_test` localhost libpq service, inventories the dump, then restores there. Until protected credentials and a disposable local PostgreSQL target are approved, this remains a manual operational blocker—not a claim that hosted production data is backed up locally.

Logical PostgreSQL dumps do **not** include Supabase Storage objects. A separate approved private-object backup procedure must enumerate only authorized buckets/objects with an audited server-side principal, write encrypted/mode-restricted archives, record object inventory and checksums, and perform an isolated restore test. That procedure is currently blocked pending storage scope, retention, and credential approval; do not claim document/blob recovery coverage from the database dump.
