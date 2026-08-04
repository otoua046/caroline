# Caroline repository handoff

## Verified inventory

- VPS: `192.99.70.169`, Ubuntu **22.04.5**. Connect with `ssh -l sam caroline`; the alias alone uses the wrong local username.
- Docker `29.7.1`, Compose `5.4.0`, Caddy `2.11.4`; `sam` is in `docker` and `sudo` groups but `sudo -n` is unavailable.
- Existing runtime: `/home/sam/caroline/docker-compose.yml`, container `caroline`, data bind mount `/home/sam/caroline-data:/opt/data`, `HERMES_HOME=/opt/data`. Host ports remain `127.0.0.1:8000` and `127.0.0.1:8642` only.
- Dashboard: `/home/sam/caroline-dashboard`; releases and state live below it. Backups live in `/home/sam/caroline-dashboard/backups`.
- Supabase project ref: `vownlsxebcyjhfvxetgq`; active database is PostgreSQL 17.6.
- Public dashboard domain in scope: `dashboard.caroline.itsai.solutions`. Auth and webhook domains are not in scope.

## Source of truth and deployment

Source-controlled identity is `runtime/SOUL.md` and exactly six skills in `runtime/default-skills/`. Production secrets are server-only files, never repository inputs. Build the dashboard off-VPS, then transfer it with `docker save | ssh -l sam caroline docker load`; do not run unbounded Next builds on the 2-vCPU VPS.

Apply the runtime network override, never replace the existing compose file:

```sh
docker compose -f /home/sam/caroline/docker-compose.yml -f /home/sam/caroline-dashboard/compose.caroline.override.yml config -q
docker compose -f /home/sam/caroline/docker-compose.yml -f /home/sam/caroline-dashboard/compose.caroline.override.yml up -d
```

Runtime deployment is `deploy/scripts/deploy-runtime-identity.sh --dry-run`, then only after review `--apply`. It backs up safe live files, uses the Hermes config CLI, requires `hermes config check`, and validates authenticated `/v1/capabilities`. If this cannot prove `["no_mcp"]` and a concurrency limit of two with no prohibited tools, dashboard chat stays disabled.

Dashboard deployment is `deploy/scripts/deploy-dashboard-image.sh --image-tag <immutable-tag> --public-supabase-url <publishable-url> --public-supabase-key <publishable-key> --public-app-url https://dashboard.caroline.itsai.solutions --dry-run`. It builds `linux/amd64` only, then validates the loaded image architecture before start. `NEXT_PUBLIC_*` inputs are non-secret but are build-time browser values; server secrets remain in the mode-0600 dashboard `.env`. `SUPABASE_SECRET_KEY` has exactly two server-only uses: `auth.admin.inviteUserByEmail` after ordinary invitation authorization, and the service-only `record_server_agent_action` after independent chat-context authorization. User-JWT/RLS remains the ordinary data-access path. Create its one-time safe template with `deploy/scripts/prepare-dashboard-env.sh` on the VPS, then replace `PENDING` values through authorized secret handling. Validate before start with `docker compose ... config -q`; rollback uses the timestamped copy in `/home/sam/caroline-dashboard/backups/deploy-<timestamp>/`.

The Caddy candidate must be staged with `deploy/scripts/stage-caddy-candidate.sh`. It prints the exact interactive-sudo install/reload and rollback commands. Do not use Caddy’s admin API as a deployment mechanism; its live changes are non-persistent.

## Secret and deferred-integration rules

Never print, commit, log, or place secrets in examples. `/home/sam/caroline/.env` contains the runtime-only API configuration and key; dashboard server-only settings belong in `/home/sam/caroline-dashboard/.env` mode 0600. No GoHighLevel, Fireflies, Calendly, Gmail, Drive, phone MCP, OAuth, webhook, cron-sync, ingestion, or browser-automation integration is connected or authorized.
