# Deployment

Production changes happen only through explicit deployment commands. Review `env.example`, build dashboard images off-VPS, and use an immutable tag:

```sh
deploy/scripts/deploy-dashboard-image.sh --image-tag caroline-dashboard:BUILD_IDENTIFIER --public-supabase-url PENDING --public-supabase-key PENDING --public-app-url https://dashboard.caroline.itsai.solutions --dry-run
deploy/scripts/deploy-runtime-identity.sh --dry-run
deploy/scripts/stage-caddy-candidate.sh --dry-run
```

The dashboard build command additionally requires explicit `--public-supabase-url`, `--public-supabase-key`, and `--public-app-url` values. These are publishable browser configuration and are intentionally build arguments; server secrets are never build arguments. The dashboard source now includes its committed lockfile and application entrypoints; the Dockerfile uses `npm ci` rather than a mutable install. A production image build still depends on the dashboard validation suite passing on the trusted build host.

On the VPS, create `caroline-internal` as a normal user-defined external bridge with no published listener (not Docker `--internal`, because Hermes and the dashboard need outbound access), stage the override, and validate it with the original compose file. Keep Hermes host port `127.0.0.1:8642`; dashboard calls `http://caroline:8642` only over that private network. The runtime deploy script generates or preserves a 64-hex-character API key without printing it, then merges the required runtime values into the existing mode-0600 `.env` without discarding future entries.

Before any change, scripts stage a timestamped release, use `cp -a` where live files exist, validate candidates, and record rollback. Dashboard deployment writes its executable rollback script before creating the bridge or replacing stable compose files; it records whether this is a first deployment, the previous runtime override, and the running dashboard image. It waits up to 60 seconds for the dashboard health check. A failed post-mutation deployment leaves the exact rollback command in its timestamped backup directory and never deletes images automatically. Caddy must use the explicit operator command printed by the staging script; its candidate preserves the default `:80` route. The running Caddy admin API is not persistent configuration.

## Known limitations and manual steps

The hosted Supabase project already contains the foundation migration and `supabase/seeds/001_reference_data.sql`, with the standard `public` and `graphql_public` schemas exposed alongside the application `dashboard_api` schema while `legal_ops` remains unexposed. Before release, verify hosted migration history includes every committed forward migration in `supabase/migrations/` (including the client/matter-returning, creator-bootstrap-grant, and access-management-catalog migrations), regenerate hosted types when signatures change, and run the linked migration/lint/advisor checks. The first real owner remains a manual operator bootstrap after that person's Auth account exists; browser users cannot self-bootstrap.

Place server-only dashboard settings in the VPS mode-0600 `.env`; `SUPABASE_SECRET_KEY` remains server-only for the Admin invite path and service-only chat audit writer. The existing-user invitation magic-link fallback uses a separate, non-persisting publishable-key server client, so it does not alter the inviter's session or expose account existence. No secret belongs in a `NEXT_PUBLIC_*` variable.

Run `deploy/scripts/verify-runtime-api.sh` after deployment; it authenticates `/v1/capabilities`, `/v1/toolsets`, and `/health/detailed`, and fails closed unless the native/default MCP resolution is empty. After the dashboard starts, run `deploy/scripts/verify-dashboard-health-snapshot.sh` to prove the non-root service can read the sanitized read-only health snapshot. Stage Caddy, then run only the exact interactive-sudo install/reload command printed by the staging script; the Caddy admin API is not a persistent deployment mechanism.

The release scripts provide timestamped dashboard/runtime rollback copies, but they are not a substitute for hosted database backup/PITR or an independently tested backup of private Storage objects. Configure and test those provider-side recovery capabilities before relying on production data. GoHighLevel, Fireflies, Calendly, Gmail, Drive, phone, OAuth, webhooks, polling, and other integrations remain deferred and unconnected.

Run `prepare-dashboard-env.sh` only once on the VPS to create a mode-0600 placeholder file; it refuses to overwrite existing settings. An authorized operator must securely fill server secrets. `SUPABASE_SECRET_KEY` has two isolated server-side uses: the Users & Access invitation handler's `auth.admin.inviteUserByEmail`, and the chat handler's service-only `record_server_agent_action` after it independently authenticates and authorizes the requester. It is not a general dashboard data credential and must never reach browser code. The compose service mounts the sam-owned health-state directory read-only at `/app/state`; `CAROLINE_HEALTH_SNAPSHOT_PATH` identifies its JSON file. Its server configuration uses `HERMES_API_URL`; retain `NEXT_PUBLIC_APP_URL` at runtime because same-origin server code reads it as well as the browser bundle receiving the build-time value.
