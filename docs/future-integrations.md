# Future integrations

No external integration is connected. GoHighLevel, Fireflies, Calendly, Gmail, Google Drive, phone providers, OAuth callbacks, webhooks, scheduled sync, historical ingestion, mailbox monitoring, CRM synchronization, and browser automation are deferred.

The implemented database contracts reserve `integration_connections`, `external_identifiers`, `integration_health_events`, `sync_runs`, `sync_cursors`, and `webhook_events` for a future adapter. `sync_runs` and `sync_cursors` retain direction, idempotency, and cursor state; `webhook_events` retains delivery/processing metadata and idempotency identifiers, not raw provider payloads. A future approved adapter must declare its provider, organization, connection state, external identifiers, sync cursor/run and health records, secret location, OAuth callback convention, webhook verification and route convention, failure/retry handling, revocation, retention, audit events, and human review. These records are not credentials and do not make a provider configured.

Planned responsibilities only:

- GoHighLevel: leads, contacts, opportunities, pipelines, and conversations.
- Calendly: consultation scheduling, cancellation, and rescheduling.
- Fireflies: meetings, attendees, transcripts, and recording references.
- Gmail: administrative threads, messages, and attachments.
- Google Drive: original client/matter files, folder structure, and permission metadata.

Before approval, define the data owner, lawful purpose, minimum data set, RLS/Storage impact, server-only secret handling, retention, audit trail, failure mode, revocation, and human review. Do not grant dashboard chat integration authority or tools by default. No credential, OAuth approval, webhook route, cron job, MCP, or data backfill is authorized by these contracts.
