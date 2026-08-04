# Security

## Threat model and controls

Primary risks are public dashboard abuse, chat prompt injection, cross-tenant data exposure, leaked credentials, unsafe agent tools, host compromise, and unavailable/incorrect operational records. Controls include Caddy TLS/headers and body limit, loopback-only containers, a private Docker bridge, a non-root hardened dashboard container, server-only secrets, backups with isolated restore tests, and an API policy of exactly `["no_mcp"]`.

Dashboard chat receives untrusted input. It must not expose terminal, file, code, delegation, cron, memory, session-search, skills, MCP, browser, or integration capabilities. A deployment must authenticate to `/v1/capabilities` using the server-only key and fail closed if the expected zero-tool state cannot be parsed and proven.

## Data access

The source-controlled Supabase foundation force-enables RLS on every `legal_ops` table; `legal_ops` is private and `dashboard_api` RPCs are security invoker. All committed migrations through the access-management catalog are applied to hosted project `vownlsxebcyjhfvxetgq`, where security verification passed. Local migration and SQL tests remain separate regression evidence. Three document buckets are private and Storage object policies require matching authorized metadata/path access. Publishable keys may be exposed to browser code; runtime API keys may not. `SUPABASE_SECRET_KEY` is server-only and restricted to two audited paths: `auth.admin.inviteUserByEmail` after invitation authorization, and the service-only `record_server_agent_action` after independent chat authorization. It bypasses RLS and is prohibited for ordinary data access, document access, and browser code. Server routes must authorize every request independently of UI state.

## Incident response

See [docs/incident-response.md](docs/incident-response.md). Preserve evidence without copying client data or secrets into tickets. Rotate/revoke affected credentials through their authoritative provider, not via repository changes.

## Remaining operator responsibilities

The staged Caddy configuration is installed and active; public HTTPS for `dashboard.caroline.itsai.solutions` has passed certificate validation and an HTTP/2 login-route check. The runtime zero-tool proof is complete and the dashboard is deployed and healthy. The first real owner still requires manual operator bootstrap after that person's Auth account exists. Provider-managed database backup/PITR and independently tested private Storage recovery remain operator responsibilities.
