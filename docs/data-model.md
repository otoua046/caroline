# Data model

The source-controlled foundation is `supabase/migrations/20260803231254_legal_ops_foundation.sql`, followed by ordered forward migrations in `supabase/migrations/`. They keep operational tables in the private `legal_ops` schema and expose authenticated dashboard operations only through narrow, security-invoker RPCs in `dashboard_api`. An operator must add only `dashboard_api` to the project's exposed Data API schemas after reviewing and applying the migrations in order; `legal_ops` must never be exposed. This is implemented source state, not evidence that the hosted project has already been migrated.

Every operational record is UUID-keyed and carries organization ownership, timestamps, actor attribution where applicable, constraints, foreign keys, and soft deletion where appropriate. The model covers organizations, actors, roles, permissions, memberships, client and matter grants; clients, contacts, matter types, matters, parties and status history; consultations, tasks/dependencies, deadlines, notes and work events; document metadata, immutable versions, links, requirements and checklists; dashboard sessions, agent actions, tool runs, audit events and automation runs; plus invitation and future-integration contract records.

`integration_connections`, `external_identifiers`, `integration_health_events`, `sync_runs`, `webhook_events`, and `sync_cursors` are provider-neutral contract records only. `webhook_events` stores delivery/processing metadata and idempotency identifiers, while `sync_cursors` stores adapter/direction cursor state. They deliberately exclude credentials and unbounded provider payloads, and do not connect, ingest, poll, or synchronize any external service.

The authenticated RPC surface returns dashboard summary/list/workspace data and provides the authorized mutation paths: client/matter/task/deadline creation and updates, document registration/finalization/deletion/restoration, membership and access-grant changes, invitation preparation/acceptance, dashboard session mapping, chat-context authorization, and audit timeline/activity queries. `get_user_organizations` supplies explicit active organization choices. Organization-level chat requires one of those choices; matter chat derives its organization and rejects a mismatched supplied organization. RPCs are `security invoker`; their underlying table access still passes RLS. There are no dashboard API security-definer functions or permissive views.

## Reference seed and bootstrap

`supabase/seeds/001_reference_data.sql` seeds only Mandall Immigration, five generic matter types, these roles, and permission mappings:

- Owner / Managing Lawyer
- Lawyer
- Consultation Lawyer
- Backend Lawyer
- Case Manager
- Appointment Setter / Intake
- Administrator
- Client reserved (future use)

The owner role receives every seeded permission. Other roles are capability-limited; none receives client or matter visibility from a role alone. The seed intentionally creates no auth users, staff, clients, matters, consultations, documents, credentials, activity, or invented deadlines.

After a real Auth user exists, a database operator—not a browser user—may bootstrap the first owner with `legal_ops.bootstrap_initial_owner`. It is not granted to `anon` or `authenticated`, preventing a first-user-wins path. Subsequent staff onboarding starts with `prepare_invitation`, which holds the organization/email lock and returns `should_send`; a concurrent or still-pending invitation does not rotate the live token or send another message. Only a newly prepared invitation is delivered. Delivery failure is recorded by `mark_invitation_delivery_failed`, which revokes that pending record. Only a SHA-256 token hash is stored, while acceptance derives the account and email from the Auth JWT and atomically links actor and membership.

## Documents, audit, and test coverage

All three Storage buckets (`matter-documents`, `generated-work-product`, and `temporary-uploads`) are private. Storage RLS separates read from mutation: `document_object_authorized` allows reads only for an uploaded, nondeleted document whose exact registered path matches and whose matter is accessible; `document_object_pending_write_authorized` allows insert/update/delete only for the exact pending path and a matter writer. Consequently, a pending object is unreadable even to an authorized matter reader, and a read-only grant cannot mutate it. Finalization proves the matching pending object exists through the private policy before recording receipt and the initial version; it records uploaded/registered state, not a cryptographic integrity verification of caller-supplied checksum metadata. Document list, deleted-document, and matter-workspace responses expose newest-first version metadata (identifier, number, filename, MIME type, byte size, checksum, and timestamp) but never storage paths, buckets, or signed URLs. The narrowly scoped `get_document_download_manifest(p_document_id)` performs exact document access authorization and returns the private path and bucket only for that authorized document; the server uses it to create a short-lived signed URL. A document can optionally link a same-matter checklist requirement, which moves from missing/requested to received on finalization. The checked-in authorization tests explicitly cover pending-read denial, reader mutation denial, authorized writer finalization, uploaded-object access, and soft-delete/restore read behavior.

Mutation triggers produce audit events with authenticated actor attribution. Browser users cannot write agent actions or call the server action writer. The only server-side action writer is the service-role-granted `dashboard_api.record_server_agent_action`, used by the chat route after it has independently validated the user and authorized context.

Run `supabase db reset --local` followed by `supabase test db --local supabase/tests`. The checked-in plans contain 186 local assertions: 11 security invariants and 175 authorization tests. This documents the local test suite's scope, not a hosted-production result. They assert force-RLS coverage, private buckets, no API security-definer functions, invitation locking and failed-delivery revocation, explicit organization chat/session isolation, private document metadata/version history, omission of private object locations from list/workspace payloads, RLS-safe client and matter creation, transaction-bound creator bootstrap grants and initial contacts, and denials for cross-organization access, ungranted staff, arbitrary or restored access grants, internal notes, document objects, unauthorized chat/session mapping, actor spoofing, and browser calls to server-only audit writing.
