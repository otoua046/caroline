# Deployment

This repository does not mutate production. Review `env.example`, build dashboard images off-VPS, and use an immutable tag:

```sh
deploy/scripts/deploy-dashboard-image.sh --image-tag caroline-dashboard:BUILD_IDENTIFIER --public-supabase-url PENDING --public-supabase-key PENDING --public-app-url https://dashboard.caroline.itsai.solutions --dry-run
deploy/scripts/deploy-runtime-identity.sh --dry-run
deploy/scripts/stage-caddy-candidate.sh --dry-run
```

The dashboard build command additionally requires explicit `--public-supabase-url`, `--public-supabase-key`, and `--public-app-url` values. These are publishable browser configuration and are intentionally build arguments; server secrets are never build arguments. The dashboard source now includes its committed lockfile and application entrypoints; the Dockerfile uses `npm ci` rather than a mutable install. A production image build still depends on the dashboard validation suite passing on the trusted build host.

On the VPS, create `caroline-internal` as a normal user-defined external bridge with no published listener (not Docker `--internal`, because Hermes and the dashboard need outbound access), stage the override, and validate it with the original compose file. Keep Hermes host port `127.0.0.1:8642`; dashboard calls `http://caroline:8642` only over that private network. The runtime deploy script generates or preserves a 64-hex-character API key without printing it, then merges the required runtime values into the existing mode-0600 `.env` without discarding future entries.

Before any change, scripts stage a timestamped release, use `cp -a` where live files exist, validate candidates, and record rollback. Dashboard deployment writes its executable rollback script before creating the bridge or replacing stable compose files; it records whether this is a first deployment, the previous runtime override, and the running dashboard image. It waits up to 60 seconds for the dashboard health check. A failed post-mutation deployment leaves the exact rollback command in its timestamped backup directory and never deletes images automatically. Caddy must use the explicit operator command printed by the staging script; its candidate preserves the default `:80` route. The running Caddy admin API is not persistent configuration.

Known manual work: run `deploy/scripts/verify-runtime-api.sh` after deployment; it authenticates `/v1/capabilities`, `/v1/toolsets`, and `/health/detailed`, and fails closed unless `no_mcp` is the only enabled toolset with zero resolved tools. After the dashboard starts, run `deploy/scripts/verify-dashboard-health-snapshot.sh` to prove the non-root service can read the sanitized read-only health snapshot. Also place server-only dashboard settings in mode-0600 `.env` and perform the Caddy sudo installation after validation.

Run `prepare-dashboard-env.sh` only once on the VPS to create a mode-0600 placeholder file; it refuses to overwrite existing settings. An authorized operator must securely fill server secrets. `SUPABASE_SECRET_KEY` has two isolated server-side uses: the Users & Access invitation handler's `auth.admin.inviteUserByEmail`, and the chat handler's service-only `record_server_agent_action` after it independently authenticates and authorizes the requester. It is not a general dashboard data credential and must never reach browser code. The compose service mounts the sam-owned health-state directory read-only at `/app/state`; `CAROLINE_HEALTH_SNAPSHOT_PATH` identifies its JSON file. Its server configuration uses `HERMES_API_URL`; retain `NEXT_PUBLIC_APP_URL` at runtime because same-origin server code reads it as well as the browser bundle receiving the build-time value.
