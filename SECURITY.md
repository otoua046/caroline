# Security

## Threat model and controls

Primary risks are public dashboard abuse, chat prompt injection, cross-tenant data exposure, leaked credentials, unsafe agent tools, host compromise, and unavailable/incorrect operational records. Controls include Caddy TLS/headers and body limit, loopback-only containers, a private Docker bridge, a non-root hardened dashboard container, server-only secrets, backups with isolated restore tests, and an API policy of exactly `["no_mcp"]`.

Dashboard chat receives untrusted input. It must not expose terminal, file, code, delegation, cron, memory, session-search, skills, MCP, browser, or integration capabilities. A deployment must authenticate to `/v1/capabilities` using the server-only key and fail closed if the expected zero-tool state cannot be parsed and proven.

## Data access

The source-controlled Supabase foundation force-enables RLS on every `legal_ops` table; `legal_ops` is private and `dashboard_api` RPCs are security invoker. Three document buckets are private and Storage object policies require matching authorized metadata/path access. The migration and SQL tests are not proof of hosted-project deployment: apply and verify them before use. Publishable keys may be exposed to browser code; runtime API keys may not. `SUPABASE_SECRET_KEY` is server-only and restricted to two audited paths: `auth.admin.inviteUserByEmail` after invitation authorization, and the service-only `record_server_agent_action` after independent chat authorization. It bypasses RLS and is prohibited for ordinary data access, document access, and browser code. Server routes must authorize every request independently of UI state.

## Incident response

See [docs/incident-response.md](docs/incident-response.md). Preserve evidence without copying client data or secrets into tickets. Rotate/revoke affected credentials through their authoritative provider, not via repository changes.

## Current blockers

Caddy installation requires an interactive sudo operator; `sam` cannot write `/etc/caddy/Caddyfile`. The runtime deployment script can stage the API configuration and fails closed unless authenticated capabilities and toolsets prove exactly the `no_mcp` zero-tool policy; until that production proof is recorded, dashboard chat remains unavailable. The Supabase migration, seed, and local SQL authorization tests are implemented in source, but applying them to the hosted project, exposing only `dashboard_api`, bootstrapping a real owner, and running authenticated production verification remain supervised operator work.
