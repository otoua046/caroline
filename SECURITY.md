# Security

## Threat model and controls

Primary risks are public dashboard abuse, chat prompt injection, cross-tenant data exposure, leaked credentials, unsafe agent tools, host compromise, and unavailable/incorrect operational records. Controls include Caddy TLS/headers and body limit, loopback-only containers, a private Docker bridge, a non-root hardened dashboard container, server-only secrets, backups with isolated restore tests, and an API policy of exactly `["no_mcp"]`.

Dashboard chat receives untrusted input. It must not expose terminal, file, code, delegation, cron, memory, session-search, skills, MCP, browser, or integration capabilities. A deployment must authenticate to `/v1/capabilities` using the server-only key and fail closed if the expected zero-tool state cannot be parsed and proven.

## Data access

Supabase access must use least privilege: enable RLS on application tables, define policy per authenticated role and matter scope, and keep storage buckets private by default with scoped, time-limited access where needed. Publishable keys may be exposed to browser code; runtime API keys may not. `SUPABASE_SECRET_KEY` is server-only and restricted to the audited `auth.admin.inviteUserByEmail` invitation route; it bypasses RLS and is prohibited for ordinary data access, chat, and browser code. Server routes must authorize every request independently of UI state.

## Incident response

See [docs/incident-response.md](docs/incident-response.md). Preserve evidence without copying client data or secrets into tickets. Rotate/revoke affected credentials through their authoritative provider, not via repository changes.

## Current blockers

Caddy installation requires an interactive sudo operator; `sam` cannot write `/etc/caddy/Caddyfile`. The runtime API is presently disabled until its server-only key/configuration is applied. No chat capability shape has yet been observed, so the deploy script deliberately fails closed if its parser is not confirmed. Supabase RLS/storage policies depend on the dashboard data model and must be reviewed with implementation.
