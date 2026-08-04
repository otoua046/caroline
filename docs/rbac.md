# RBAC and data access

Authentication establishes an Auth identity. `legal_ops.actors.auth_user_id` maps that identity to an actor; an active `organization_memberships` row supplies a role; explicit `client_access` or `matter_access` grants supply record scope. RLS force-enforcement applies to every `legal_ops` table, so a dashboard filter or role alone never grants access.

Roles provide capabilities, not blanket data visibility. The seeded Owner / Managing Lawyer role has all seeded permissions. Lawyers, consultation lawyers, backend lawyers, case managers, appointment setters/intake, and administrators receive only their documented functional permissions; `client-reserved` has no current operational access. Administrators manage memberships and record grants but do not gain client/matter access merely by administration. Grants have read/write/manage levels and may expire.

Read/write checks combine organization membership, the relevant role permission, and record scope. A client grant can permit associated records where the policy allows; a matter grant is required for matter-scoped records. Internal notes, work events, audit events, documents, dashboard sessions, and chat context have stricter matter/staff checks. Access managers can create or revoke grants only for active organization members.

Creating a client or matter has one deliberately narrow bootstrap exception: a role with the matching create permission receives only its own non-expiring `manage` grant for the record it just created. The INSERT policy proves that creation from the database-generated audit event in the current transaction, and requires the actor and granter to match the current actor exactly. It cannot grant another actor, change the level or expiry, manage later grants, or restore a revoked historical grant. A `clients.create`-only role may also create the one matching initial contact during that same client-creation transaction; later contact writes still require `clients.write`.

Access managers can use a separate minimal grant-management catalog when ordinary record RLS does not show them a client or matter. It contains only the identifiers and labels needed to select a grant target: client id/name/organization, or matter id/title/reference/client id/client name/organization. The catalog and grant mutation resolvers require `access.manage`; they do not broaden ordinary client or matter lists, workspaces, documents, or other record visibility. Matter-grant ledger rows are visible to access managers only for the existing Users & Access grant summary.

The browser uses a publishable Supabase key with the authenticated user's JWT and calls only `dashboard_api` RPCs. The private `legal_ops` schema is not exposed through the Data API. Dashboard RPCs are security invoker and retain table/RLS checks; they do not bypass them. The negative SQL tests cover cross-organization and ungranted-matter denial, internal-note denial, document object denial, unauthorized chat/session denial, and actor-spoofing denial.

## Invitations and server exceptions

Initial owner creation is a controlled database-operator action using `legal_ops.bootstrap_initial_owner`; it is deliberately unavailable to `anon` and `authenticated`. Thereafter, a member with `members.manage` creates a hashed, expiring invitation. The accepted token is matched to the authenticated user's JWT email, then atomically creates/links the actor and membership. There is no browser endpoint that chooses an arbitrary actor identity.

`SUPABASE_SECRET_KEY` is server-only and has exactly two isolated uses:

- `auth.admin.inviteUserByEmail` in the authenticated, rate-limited invitation route, after the ordinary JWT/RLS path has created and authorized the pending invitation.
- `dashboard_api.record_server_agent_action` in the chat route, after independent user authentication and `authorize_chat_context` validation, to make server-attributed audit records that browser callers cannot forge.

It is prohibited for ordinary dashboard reads/writes, document access, browser code, and any broader data bypass. Any new use requires an explicit security design review.
