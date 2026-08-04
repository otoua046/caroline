-- Caroline legal-operations foundation.  This is intentionally forward-only.
-- `legal_ops` is not an exposed Data API schema. `dashboard_api` is the narrow
-- application-facing schema and must be added to the hosted project's exposed
-- schemas by an operator after review.

create extension if not exists pgcrypto;

create schema if not exists legal_ops;
create schema if not exists dashboard_api;

revoke all on schema legal_ops from public, anon, authenticated;
revoke all on schema dashboard_api from public, anon;
grant usage on schema dashboard_api to authenticated;

create table legal_ops.organizations (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (slug ~ '^[a-z0-9][a-z0-9-]{1,62}$'),
  name text not null check (length(trim(name)) > 0),
  status text not null default 'active' check (status in ('active', 'suspended', 'archived')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table legal_ops.actors (
  id uuid primary key default gen_random_uuid(),
  auth_user_id uuid not null unique references auth.users(id) on delete restrict,
  display_name text,
  email text,
  status text not null default 'active' check (status in ('active', 'disabled')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table legal_ops.roles (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (slug ~ '^[a-z0-9][a-z0-9-]{1,62}$'),
  name text not null,
  is_client_role boolean not null default false,
  created_at timestamptz not null default now()
);

create table legal_ops.permissions (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (slug ~ '^[a-z0-9][a-z0-9.-]{2,100}$'),
  description text not null,
  created_at timestamptz not null default now()
);

create table legal_ops.role_permissions (
  role_id uuid not null references legal_ops.roles(id) on delete cascade,
  permission_id uuid not null references legal_ops.permissions(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (role_id, permission_id)
);

create table legal_ops.organization_memberships (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  actor_id uuid not null references legal_ops.actors(id) on delete restrict,
  role_id uuid not null references legal_ops.roles(id) on delete restrict,
  status text not null default 'active' check (status in ('invited', 'active', 'suspended', 'revoked')),
  invited_by_actor_id uuid references legal_ops.actors(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  revoked_at timestamptz,
  unique (organization_id, actor_id)
);

create table legal_ops.clients (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  display_name text not null check (length(trim(display_name)) > 0),
  status text not null default 'prospect' check (status in ('prospect', 'active', 'inactive', 'archived')),
  source text not null default 'manual',
  external_id text,
  created_by_actor_id uuid references legal_ops.actors(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (organization_id, source, external_id)
);

create table legal_ops.client_access (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  client_id uuid not null references legal_ops.clients(id) on delete cascade,
  actor_id uuid not null references legal_ops.actors(id) on delete cascade,
  access_level text not null default 'read' check (access_level in ('read', 'write', 'manage')),
  granted_by_actor_id uuid references legal_ops.actors(id) on delete set null,
  expires_at timestamptz,
  created_at timestamptz not null default now(),
  unique (client_id, actor_id)
);

create table legal_ops.contacts (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  client_id uuid not null references legal_ops.clients(id) on delete cascade,
  full_name text not null,
  email text,
  phone text,
  relationship text not null default 'client',
  source text not null default 'manual',
  external_id text,
  created_by_actor_id uuid references legal_ops.actors(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (organization_id, source, external_id)
);

create table legal_ops.matter_types (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid references legal_ops.organizations(id) on delete cascade,
  slug text not null,
  name text not null,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  unique nulls not distinct (organization_id, slug)
);

create table legal_ops.matters (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  client_id uuid not null references legal_ops.clients(id) on delete restrict,
  matter_type_id uuid references legal_ops.matter_types(id) on delete restrict,
  reference_number text not null,
  title text not null,
  status text not null default 'intake' check (status in ('intake', 'active', 'waiting_client', 'submitted', 'closed', 'archived')),
  source text not null default 'manual',
  external_id text,
  opened_at timestamptz not null default now(),
  closed_at timestamptz,
  created_by_actor_id uuid references legal_ops.actors(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (organization_id, reference_number),
  unique (organization_id, source, external_id)
);

create table legal_ops.matter_access (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  matter_id uuid not null references legal_ops.matters(id) on delete cascade,
  actor_id uuid not null references legal_ops.actors(id) on delete cascade,
  access_level text not null default 'read' check (access_level in ('read', 'write', 'manage')),
  granted_by_actor_id uuid references legal_ops.actors(id) on delete set null,
  expires_at timestamptz,
  created_at timestamptz not null default now(),
  unique (matter_id, actor_id)
);

create table legal_ops.matter_parties (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  matter_id uuid not null references legal_ops.matters(id) on delete cascade,
  contact_id uuid references legal_ops.contacts(id) on delete set null,
  party_name text,
  party_role text not null,
  created_by_actor_id uuid references legal_ops.actors(id) on delete set null,
  created_at timestamptz not null default now(),
  check (contact_id is not null or party_name is not null)
);

create table legal_ops.matter_status_history (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  matter_id uuid not null references legal_ops.matters(id) on delete cascade,
  from_status text,
  to_status text not null,
  changed_by_actor_id uuid references legal_ops.actors(id) on delete set null,
  source text not null default 'manual',
  created_at timestamptz not null default now()
);

create table legal_ops.consultations (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  client_id uuid not null references legal_ops.clients(id) on delete restrict,
  matter_id uuid references legal_ops.matters(id) on delete set null,
  assigned_actor_id uuid references legal_ops.actors(id) on delete set null,
  status text not null default 'scheduled' check (status in ('scheduled', 'completed', 'cancelled', 'no_show')),
  scheduled_for timestamptz,
  source text not null default 'manual',
  external_id text,
  created_by_actor_id uuid references legal_ops.actors(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id, source, external_id)
);

create table legal_ops.tasks (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  client_id uuid references legal_ops.clients(id) on delete set null,
  matter_id uuid references legal_ops.matters(id) on delete cascade,
  title text not null,
  description text,
  status text not null default 'open' check (status in ('open', 'in_progress', 'blocked', 'completed', 'cancelled')),
  priority text not null default 'normal' check (priority in ('low', 'normal', 'high', 'urgent')),
  blocker text check (blocker is null or length(blocker) between 1 and 2000),
  due_at timestamptz,
  assigned_actor_id uuid references legal_ops.actors(id) on delete set null,
  completed_at timestamptz,
  created_by_actor_id uuid references legal_ops.actors(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  check (client_id is not null or matter_id is not null),
  check ((status = 'blocked') = (blocker is not null))
);

create table legal_ops.task_dependencies (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  task_id uuid not null references legal_ops.tasks(id) on delete cascade,
  depends_on_task_id uuid not null references legal_ops.tasks(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (task_id, depends_on_task_id),
  check (task_id <> depends_on_task_id)
);

create table legal_ops.deadlines (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  client_id uuid references legal_ops.clients(id) on delete set null,
  matter_id uuid references legal_ops.matters(id) on delete cascade,
  title text not null,
  due_at timestamptz not null,
  status text not null default 'open' check (status in ('open', 'met', 'missed', 'cancelled')),
  source text not null default 'manual',
  external_id text,
  created_by_actor_id uuid references legal_ops.actors(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (client_id is not null or matter_id is not null),
  unique (organization_id, source, external_id)
);

create table legal_ops.notes (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  client_id uuid references legal_ops.clients(id) on delete set null,
  matter_id uuid references legal_ops.matters(id) on delete cascade,
  body text not null,
  visibility text not null default 'internal' check (visibility in ('internal', 'client_shared')),
  created_by_actor_id uuid references legal_ops.actors(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  check (client_id is not null or matter_id is not null)
);

create table legal_ops.work_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  matter_id uuid references legal_ops.matters(id) on delete cascade,
  actor_id uuid references legal_ops.actors(id) on delete set null,
  event_type text not null,
  occurred_at timestamptz not null default now(),
  source text not null default 'manual',
  provenance jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create table legal_ops.documents (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  client_id uuid not null references legal_ops.clients(id) on delete restrict,
  matter_id uuid not null references legal_ops.matters(id) on delete restrict,
  document_type text not null check (document_type ~ '^[a-z0-9][a-z0-9_-]{1,62}$'),
  title text not null,
  status text not null default 'pending' check (status in ('pending', 'uploaded', 'reviewed', 'rejected', 'superseded')),
  original_filename text not null check (length(original_filename) between 1 and 255),
  mime_type text,
  byte_size bigint check (byte_size is null or byte_size >= 0),
  checksum text,
  confidentiality text not null default 'confidential' check (confidentiality in ('restricted', 'confidential', 'client_shared')),
  storage_bucket text not null check (storage_bucket in ('matter-documents', 'generated-work-product', 'temporary-uploads')),
  storage_path text not null unique,
  source text not null default 'manual',
  external_id text,
  created_by_actor_id uuid references legal_ops.actors(id) on delete set null,
  uploaded_by_actor_id uuid references legal_ops.actors(id) on delete set null,
  received_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (organization_id, source, external_id)
);

create table legal_ops.document_versions (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  document_id uuid not null references legal_ops.documents(id) on delete cascade,
  version_number integer not null check (version_number > 0),
  storage_bucket text not null check (storage_bucket in ('matter-documents', 'generated-work-product', 'temporary-uploads')),
  storage_path text not null unique,
  original_filename text not null check (length(original_filename) between 1 and 255),
  mime_type text,
  byte_size bigint check (byte_size is null or byte_size >= 0),
  checksum text,
  created_by_actor_id uuid references legal_ops.actors(id) on delete set null,
  created_at timestamptz not null default now(),
  unique (document_id, version_number)
);

alter table legal_ops.document_versions
  add constraint document_versions_id_organization_document_key unique (id, organization_id, document_id);

alter table legal_ops.documents
  add column current_version_id uuid references legal_ops.document_versions(id) on delete set null;
alter table legal_ops.documents
  add constraint documents_current_version_organization_document_fk foreign key (current_version_id, organization_id, id) references legal_ops.document_versions(id, organization_id, document_id);

create table legal_ops.document_links (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  document_id uuid not null references legal_ops.documents(id) on delete cascade,
  matter_id uuid references legal_ops.matters(id) on delete cascade,
  client_id uuid references legal_ops.clients(id) on delete cascade,
  link_type text not null default 'related',
  created_at timestamptz not null default now(),
  check (matter_id is not null or client_id is not null)
);

create table legal_ops.document_requirements (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  matter_id uuid not null references legal_ops.matters(id) on delete cascade,
  document_type text not null,
  required boolean not null default true,
  status text not null default 'missing' check (status in ('missing', 'requested', 'received', 'waived')),
  due_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (matter_id, document_type)
);

-- A document may satisfy one explicit matter requirement.  The composite key
-- prevents a caller from linking a requirement from another organization or
-- matter, even if it can otherwise name both UUIDs.
alter table legal_ops.document_requirements
  add constraint document_requirements_id_organization_matter_key unique (id, organization_id, matter_id);
alter table legal_ops.documents
  add column document_requirement_id uuid,
  add constraint documents_requirement_organization_matter_fk foreign key (document_requirement_id, organization_id, matter_id) references legal_ops.document_requirements(id, organization_id, matter_id);

create table legal_ops.document_checklists (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  matter_id uuid not null references legal_ops.matters(id) on delete cascade,
  name text not null,
  status text not null default 'open' check (status in ('open', 'complete', 'cancelled')),
  created_by_actor_id uuid references legal_ops.actors(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table legal_ops.dashboard_sessions (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  actor_id uuid not null references legal_ops.actors(id) on delete cascade,
  matter_id uuid references legal_ops.matters(id) on delete set null,
  client_session_id text not null,
  hermes_context_key uuid not null default gen_random_uuid(),
  status text not null default 'active' check (status in ('active', 'closed', 'expired')),
  created_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now(),
  expires_at timestamptz,
  unique (actor_id, client_session_id)
);

create table legal_ops.agent_actions (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  actor_id uuid not null references legal_ops.actors(id) on delete restrict,
  matter_id uuid references legal_ops.matters(id) on delete set null,
  dashboard_session_id uuid references legal_ops.dashboard_sessions(id) on delete set null,
  action_type text not null,
  status text not null check (status in ('requested', 'running', 'succeeded', 'failed', 'denied')),
  origin text not null default 'user_requested' check (origin in ('user_requested', 'autonomous')),
  request_metadata jsonb not null default '{}'::jsonb,
  result_metadata jsonb not null default '{}'::jsonb,
  idempotency_key text,
  created_at timestamptz not null default now(),
  completed_at timestamptz,
  unique (organization_id, idempotency_key)
);

create table legal_ops.tool_runs (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  actor_id uuid references legal_ops.actors(id) on delete set null,
  matter_id uuid references legal_ops.matters(id) on delete set null,
  agent_action_id uuid references legal_ops.agent_actions(id) on delete cascade,
  tool_name text not null,
  status text not null check (status in ('requested', 'running', 'succeeded', 'failed', 'denied')),
  idempotency_key text,
  started_at timestamptz not null default now(),
  finished_at timestamptz,
  created_at timestamptz not null default now(),
  unique (organization_id, idempotency_key)
);

create table legal_ops.audit_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  actor_id uuid references legal_ops.actors(id) on delete set null,
  matter_id uuid references legal_ops.matters(id) on delete set null,
  event_type text not null,
  entity_type text not null,
  entity_id uuid,
  provenance jsonb not null default '{}'::jsonb,
  occurred_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create table legal_ops.automation_runs (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  matter_id uuid references legal_ops.matters(id) on delete set null,
  triggered_by_actor_id uuid references legal_ops.actors(id) on delete set null,
  automation_name text not null,
  status text not null check (status in ('queued', 'running', 'succeeded', 'failed', 'cancelled')),
  idempotency_key text,
  started_at timestamptz,
  finished_at timestamptz,
  created_at timestamptz not null default now(),
  unique (organization_id, idempotency_key)
);

create table legal_ops.integration_connections (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  provider text not null,
  connection_name text not null,
  status text not null default 'pending' check (status in ('pending', 'connected', 'degraded', 'disconnected', 'disabled')),
  credential_reference text,
  config jsonb not null default '{}'::jsonb,
  created_by_actor_id uuid references legal_ops.actors(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id, provider, connection_name)
);

create table legal_ops.external_identifiers (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  integration_connection_id uuid references legal_ops.integration_connections(id) on delete cascade,
  entity_type text not null,
  entity_id uuid not null,
  provider text not null,
  external_id text not null,
  source text not null default 'adapter',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id, provider, entity_type, external_id),
  unique (integration_connection_id, entity_type, entity_id)
);

create table legal_ops.integration_health_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  integration_connection_id uuid not null references legal_ops.integration_connections(id) on delete cascade,
  status text not null check (status in ('healthy', 'degraded', 'failed', 'disabled')),
  detail text,
  occurred_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create table legal_ops.invitations (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  email text not null,
  role_id uuid not null references legal_ops.roles(id) on delete restrict,
  invitation_token_hash text not null unique,
  status text not null default 'pending' check (status in ('pending', 'accepted', 'revoked', 'expired')),
  invited_by_actor_id uuid references legal_ops.actors(id) on delete set null,
  expires_at timestamptz not null,
  accepted_at timestamptz,
  created_at timestamptz not null default now()
);

-- Preserve invitation history while allowing a later re-invitation after a
-- revoked or accepted one.  Only one unconsumed invitation may exist per
-- organization/email pair.
create unique index invitations_one_pending_email_key on legal_ops.invitations (organization_id, lower(email)) where status = 'pending';

create table legal_ops.sync_runs (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  integration_connection_id uuid references legal_ops.integration_connections(id) on delete set null,
  adapter_name text not null,
  direction text not null check (direction in ('import', 'export', 'bidirectional')),
  status text not null check (status in ('queued', 'running', 'succeeded', 'failed', 'cancelled')),
  cursor jsonb not null default '{}'::jsonb,
  idempotency_key text,
  started_at timestamptz,
  finished_at timestamptz,
  created_at timestamptz not null default now(),
  unique (organization_id, adapter_name, idempotency_key)
);

-- Provider-neutral deferred-integration contracts. These retain delivery and
-- processing metadata only; credentials and unbounded provider payloads are
-- deliberately excluded from the operational database.
create table legal_ops.webhook_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  integration_connection_id uuid references legal_ops.integration_connections(id) on delete set null,
  provider text not null,
  event_type text not null,
  external_event_id text,
  idempotency_key text,
  status text not null default 'received' check (status in ('received', 'processing', 'processed', 'failed', 'ignored')),
  payload_metadata jsonb not null default '{}'::jsonb,
  received_at timestamptz not null default now(),
  processed_at timestamptz,
  created_at timestamptz not null default now(),
  unique (organization_id, provider, external_event_id),
  unique (organization_id, idempotency_key)
);

create table legal_ops.sync_cursors (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references legal_ops.organizations(id) on delete restrict,
  integration_connection_id uuid references legal_ops.integration_connections(id) on delete cascade,
  adapter_name text not null,
  direction text not null check (direction in ('import', 'export', 'bidirectional')),
  cursor jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  unique nulls not distinct (integration_connection_id, adapter_name, direction)
);

-- Every relation that carries organization_id must agree with the organization
-- of its scoped parent. These composite keys make forged cross-organization
-- IDs impossible even for a caller that can reach the private schema outside
-- the curated RPC surface. Nullable optional parents intentionally retain the
-- ordinary SQL null semantics (no parent is asserted when all key parts are
-- null).
alter table legal_ops.clients add constraint clients_id_organization_key unique (id, organization_id);
alter table legal_ops.contacts add constraint contacts_id_organization_key unique (id, organization_id);
alter table legal_ops.matter_types add constraint matter_types_id_organization_key unique (id, organization_id);
alter table legal_ops.matters add constraint matters_id_organization_key unique (id, organization_id);
alter table legal_ops.tasks add constraint tasks_id_organization_key unique (id, organization_id);
alter table legal_ops.documents add constraint documents_id_organization_key unique (id, organization_id);
alter table legal_ops.document_versions add constraint document_versions_id_organization_key unique (id, organization_id);
alter table legal_ops.dashboard_sessions add constraint dashboard_sessions_id_organization_key unique (id, organization_id);
alter table legal_ops.agent_actions add constraint agent_actions_id_organization_key unique (id, organization_id);
alter table legal_ops.integration_connections add constraint integration_connections_id_organization_key unique (id, organization_id);

alter table legal_ops.organization_memberships
  add constraint organization_memberships_actor_organization_key unique (actor_id, organization_id),
  add constraint organization_memberships_inviter_organization_fk foreign key (invited_by_actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id);

alter table legal_ops.clients
  add constraint clients_created_by_membership_fk foreign key (created_by_actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id);
alter table legal_ops.client_access
  add constraint client_access_client_organization_fk foreign key (client_id, organization_id) references legal_ops.clients(id, organization_id),
  add constraint client_access_actor_organization_fk foreign key (actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id),
  add constraint client_access_granted_by_organization_fk foreign key (granted_by_actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id);
alter table legal_ops.contacts
  add constraint contacts_client_organization_fk foreign key (client_id, organization_id) references legal_ops.clients(id, organization_id),
  add constraint contacts_created_by_organization_fk foreign key (created_by_actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id);
alter table legal_ops.matters
  add constraint matters_client_organization_fk foreign key (client_id, organization_id) references legal_ops.clients(id, organization_id),
  add constraint matters_matter_type_organization_fk foreign key (matter_type_id, organization_id) references legal_ops.matter_types(id, organization_id),
  add constraint matters_created_by_organization_fk foreign key (created_by_actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id);
alter table legal_ops.matter_access
  add constraint matter_access_matter_organization_fk foreign key (matter_id, organization_id) references legal_ops.matters(id, organization_id),
  add constraint matter_access_actor_organization_fk foreign key (actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id),
  add constraint matter_access_granted_by_organization_fk foreign key (granted_by_actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id);
alter table legal_ops.matter_parties
  add constraint matter_parties_matter_organization_fk foreign key (matter_id, organization_id) references legal_ops.matters(id, organization_id),
  add constraint matter_parties_contact_organization_fk foreign key (contact_id, organization_id) references legal_ops.contacts(id, organization_id),
  add constraint matter_parties_created_by_organization_fk foreign key (created_by_actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id);
alter table legal_ops.matter_status_history
  add constraint matter_status_history_matter_organization_fk foreign key (matter_id, organization_id) references legal_ops.matters(id, organization_id),
  add constraint matter_status_history_changed_by_organization_fk foreign key (changed_by_actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id);
alter table legal_ops.consultations
  add constraint consultations_client_organization_fk foreign key (client_id, organization_id) references legal_ops.clients(id, organization_id),
  add constraint consultations_matter_organization_fk foreign key (matter_id, organization_id) references legal_ops.matters(id, organization_id),
  add constraint consultations_assigned_organization_fk foreign key (assigned_actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id),
  add constraint consultations_created_by_organization_fk foreign key (created_by_actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id);
alter table legal_ops.tasks
  add constraint tasks_client_organization_fk foreign key (client_id, organization_id) references legal_ops.clients(id, organization_id),
  add constraint tasks_matter_organization_fk foreign key (matter_id, organization_id) references legal_ops.matters(id, organization_id),
  add constraint tasks_assigned_organization_fk foreign key (assigned_actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id),
  add constraint tasks_created_by_organization_fk foreign key (created_by_actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id);
alter table legal_ops.task_dependencies
  add constraint task_dependencies_task_organization_fk foreign key (task_id, organization_id) references legal_ops.tasks(id, organization_id),
  add constraint task_dependencies_depends_organization_fk foreign key (depends_on_task_id, organization_id) references legal_ops.tasks(id, organization_id);
alter table legal_ops.deadlines
  add constraint deadlines_client_organization_fk foreign key (client_id, organization_id) references legal_ops.clients(id, organization_id),
  add constraint deadlines_matter_organization_fk foreign key (matter_id, organization_id) references legal_ops.matters(id, organization_id),
  add constraint deadlines_created_by_organization_fk foreign key (created_by_actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id);
alter table legal_ops.notes
  add constraint notes_client_organization_fk foreign key (client_id, organization_id) references legal_ops.clients(id, organization_id),
  add constraint notes_matter_organization_fk foreign key (matter_id, organization_id) references legal_ops.matters(id, organization_id),
  add constraint notes_created_by_organization_fk foreign key (created_by_actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id);
alter table legal_ops.work_events
  add constraint work_events_matter_organization_fk foreign key (matter_id, organization_id) references legal_ops.matters(id, organization_id),
  add constraint work_events_actor_organization_fk foreign key (actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id);
alter table legal_ops.documents
  add constraint documents_client_organization_fk foreign key (client_id, organization_id) references legal_ops.clients(id, organization_id),
  add constraint documents_matter_organization_fk foreign key (matter_id, organization_id) references legal_ops.matters(id, organization_id),
  add constraint documents_created_by_organization_fk foreign key (created_by_actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id),
  add constraint documents_uploaded_by_organization_fk foreign key (uploaded_by_actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id);
alter table legal_ops.document_versions
  add constraint document_versions_document_organization_fk foreign key (document_id, organization_id) references legal_ops.documents(id, organization_id),
  add constraint document_versions_created_by_organization_fk foreign key (created_by_actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id);
alter table legal_ops.document_links
  add constraint document_links_document_organization_fk foreign key (document_id, organization_id) references legal_ops.documents(id, organization_id),
  add constraint document_links_matter_organization_fk foreign key (matter_id, organization_id) references legal_ops.matters(id, organization_id),
  add constraint document_links_client_organization_fk foreign key (client_id, organization_id) references legal_ops.clients(id, organization_id);
alter table legal_ops.document_requirements
  add constraint document_requirements_matter_organization_fk foreign key (matter_id, organization_id) references legal_ops.matters(id, organization_id);
alter table legal_ops.document_checklists
  add constraint document_checklists_matter_organization_fk foreign key (matter_id, organization_id) references legal_ops.matters(id, organization_id),
  add constraint document_checklists_created_by_organization_fk foreign key (created_by_actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id);
alter table legal_ops.dashboard_sessions
  add constraint dashboard_sessions_actor_organization_fk foreign key (actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id),
  add constraint dashboard_sessions_matter_organization_fk foreign key (matter_id, organization_id) references legal_ops.matters(id, organization_id);
alter table legal_ops.agent_actions
  add constraint agent_actions_actor_organization_fk foreign key (actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id),
  add constraint agent_actions_matter_organization_fk foreign key (matter_id, organization_id) references legal_ops.matters(id, organization_id),
  add constraint agent_actions_session_organization_fk foreign key (dashboard_session_id, organization_id) references legal_ops.dashboard_sessions(id, organization_id);
alter table legal_ops.tool_runs
  add constraint tool_runs_actor_organization_fk foreign key (actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id),
  add constraint tool_runs_matter_organization_fk foreign key (matter_id, organization_id) references legal_ops.matters(id, organization_id),
  add constraint tool_runs_action_organization_fk foreign key (agent_action_id, organization_id) references legal_ops.agent_actions(id, organization_id);
alter table legal_ops.audit_events
  add constraint audit_events_actor_organization_fk foreign key (actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id),
  add constraint audit_events_matter_organization_fk foreign key (matter_id, organization_id) references legal_ops.matters(id, organization_id);
alter table legal_ops.automation_runs
  add constraint automation_runs_matter_organization_fk foreign key (matter_id, organization_id) references legal_ops.matters(id, organization_id),
  add constraint automation_runs_actor_organization_fk foreign key (triggered_by_actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id);
alter table legal_ops.integration_connections
  add constraint integration_connections_created_by_organization_fk foreign key (created_by_actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id);
alter table legal_ops.external_identifiers
  add constraint external_identifiers_connection_organization_fk foreign key (integration_connection_id, organization_id) references legal_ops.integration_connections(id, organization_id);
alter table legal_ops.integration_health_events
  add constraint integration_health_connection_organization_fk foreign key (integration_connection_id, organization_id) references legal_ops.integration_connections(id, organization_id);
alter table legal_ops.invitations
  add constraint invitations_inviter_organization_fk foreign key (invited_by_actor_id, organization_id) references legal_ops.organization_memberships(actor_id, organization_id);
alter table legal_ops.sync_runs
  add constraint sync_runs_connection_organization_fk foreign key (integration_connection_id, organization_id) references legal_ops.integration_connections(id, organization_id);
alter table legal_ops.webhook_events
  add constraint webhook_events_connection_organization_fk foreign key (integration_connection_id, organization_id) references legal_ops.integration_connections(id, organization_id);
alter table legal_ops.sync_cursors
  add constraint sync_cursors_connection_organization_fk foreign key (integration_connection_id, organization_id) references legal_ops.integration_connections(id, organization_id);

-- Index every FK and every policy discriminator. Composite indexes make the
-- access helpers' organization + actor/matter predicates inexpensive.
create index on legal_ops.organization_memberships (organization_id, actor_id) where status = 'active';
create index on legal_ops.organization_memberships (actor_id, organization_id) where status = 'active';
create index on legal_ops.clients (organization_id) where deleted_at is null;
create index on legal_ops.client_access (actor_id, client_id) where expires_at is null;
create index on legal_ops.client_access (client_id, actor_id) where expires_at is null;
create index on legal_ops.contacts (client_id);
create index on legal_ops.matters (organization_id, client_id) where deleted_at is null;
create index on legal_ops.matters (client_id) where deleted_at is null;
create index on legal_ops.matter_access (actor_id, matter_id) where expires_at is null;
create index on legal_ops.matter_access (matter_id, actor_id) where expires_at is null;
create index on legal_ops.matter_parties (matter_id);
create index on legal_ops.matter_status_history (matter_id, created_at desc);
create index on legal_ops.consultations (client_id, matter_id);
create index on legal_ops.tasks (matter_id, status, due_at) where deleted_at is null;
create index on legal_ops.tasks (client_id, status) where deleted_at is null;
create index on legal_ops.task_dependencies (depends_on_task_id);
create index on legal_ops.deadlines (matter_id, due_at) where status = 'open';
create index on legal_ops.deadlines (client_id, due_at) where status = 'open';
create index on legal_ops.notes (matter_id) where deleted_at is null;
create index on legal_ops.notes (client_id) where deleted_at is null;
create index on legal_ops.work_events (matter_id, occurred_at desc);
create index on legal_ops.documents (matter_id, status) where deleted_at is null;
create index on legal_ops.documents (client_id) where deleted_at is null;
create index on legal_ops.document_versions (document_id, version_number desc);
create index on legal_ops.document_links (document_id);
create index on legal_ops.document_requirements (matter_id, status);
create index on legal_ops.document_checklists (matter_id);
create index on legal_ops.dashboard_sessions (actor_id, matter_id);
create index on legal_ops.agent_actions (actor_id, created_at desc);
create index on legal_ops.agent_actions (matter_id, created_at desc);
create index on legal_ops.tool_runs (agent_action_id);
create index on legal_ops.audit_events (organization_id, occurred_at desc);
create index on legal_ops.audit_events (matter_id, occurred_at desc);
create index on legal_ops.automation_runs (matter_id, created_at desc);
create index on legal_ops.external_identifiers (entity_type, entity_id);
create index on legal_ops.integration_health_events (integration_connection_id, occurred_at desc);
create index on legal_ops.invitations (organization_id, status);
create index on legal_ops.sync_runs (integration_connection_id, created_at desc);
create index on legal_ops.webhook_events (integration_connection_id, received_at desc);
create index on legal_ops.webhook_events (organization_id, status, received_at desc);
create index on legal_ops.sync_cursors (organization_id, adapter_name);

-- Private authorization helpers. They own no caller supplied identity: every
-- check starts from auth.uid() and resolves the actor mapping internally.
create function legal_ops.current_actor_id()
returns uuid language sql stable security definer set search_path = '' as $$
  select a.id from legal_ops.actors a
  where a.auth_user_id = (select auth.uid()) and a.status = 'active' and a.deleted_at is null
$$;

create function legal_ops.is_org_member(p_organization_id uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from legal_ops.organization_memberships m
    where m.organization_id = p_organization_id
      and m.actor_id = legal_ops.current_actor_id()
      and m.status = 'active'
  )
$$;

create function legal_ops.has_permission(p_organization_id uuid, p_permission_slug text)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1
    from legal_ops.organization_memberships m
    join legal_ops.role_permissions rp on rp.role_id = m.role_id
    join legal_ops.permissions p on p.id = rp.permission_id
    where m.organization_id = p_organization_id
      and m.actor_id = legal_ops.current_actor_id()
      and m.status = 'active'
      and p.slug = p_permission_slug
  )
$$;

create function legal_ops.can_access_org(p_organization_id uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select legal_ops.is_org_member(p_organization_id)
      or exists (select 1 from legal_ops.client_access ca where ca.organization_id = p_organization_id and ca.actor_id = legal_ops.current_actor_id() and (ca.expires_at is null or ca.expires_at > now()))
      or exists (select 1 from legal_ops.matter_access ma where ma.organization_id = p_organization_id and ma.actor_id = legal_ops.current_actor_id() and (ma.expires_at is null or ma.expires_at > now()))
$$;

create function legal_ops.can_access_client(p_client_id uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from legal_ops.client_access ca
    where ca.client_id = p_client_id and ca.actor_id = legal_ops.current_actor_id()
      and (ca.expires_at is null or ca.expires_at > now())
  ) or exists (
    select 1 from legal_ops.matter_access ma
    join legal_ops.matters m on m.id = ma.matter_id
    where m.client_id = p_client_id and ma.actor_id = legal_ops.current_actor_id()
      and m.deleted_at is null and (ma.expires_at is null or ma.expires_at > now())
  )
$$;

create function legal_ops.can_access_matter(p_matter_id uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from legal_ops.matter_access ma
    where ma.matter_id = p_matter_id and ma.actor_id = legal_ops.current_actor_id()
      and (ma.expires_at is null or ma.expires_at > now())
  ) or exists (
    select 1 from legal_ops.matters m join legal_ops.client_access ca on ca.client_id = m.client_id
    where m.id = p_matter_id and m.deleted_at is null and ca.actor_id = legal_ops.current_actor_id()
      and (ca.expires_at is null or ca.expires_at > now())
  )
$$;

create function legal_ops.can_write_matter(p_matter_id uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from legal_ops.matter_access ma
    where ma.matter_id = p_matter_id and ma.actor_id = legal_ops.current_actor_id()
      and ma.access_level in ('write', 'manage') and (ma.expires_at is null or ma.expires_at > now())
  ) or exists (
    select 1 from legal_ops.matters m join legal_ops.client_access ca on ca.client_id = m.client_id
    where m.id = p_matter_id and m.deleted_at is null and ca.actor_id = legal_ops.current_actor_id()
      and ca.access_level in ('write', 'manage') and (ca.expires_at is null or ca.expires_at > now())
  )
$$;

create function legal_ops.is_staff_for_matter(p_matter_id uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select legal_ops.can_access_matter(p_matter_id) and exists (
    select 1 from legal_ops.matters mt join legal_ops.organization_memberships m on m.organization_id = mt.organization_id
    join legal_ops.roles r on r.id = m.role_id
    where mt.id = p_matter_id and m.actor_id = legal_ops.current_actor_id() and m.status = 'active' and not r.is_client_role
  )
$$;

create function legal_ops.can_read_shared_matter_staff(p_organization_id uuid, p_actor_id uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1
    from legal_ops.matter_access target_access
    join legal_ops.organization_memberships target_membership
      on target_membership.organization_id = target_access.organization_id
      and target_membership.actor_id = target_access.actor_id
      and target_membership.status = 'active'
    join legal_ops.roles target_role on target_role.id = target_membership.role_id and not target_role.is_client_role
    join legal_ops.matter_access viewer_access
      on viewer_access.matter_id = target_access.matter_id
      and viewer_access.actor_id = legal_ops.current_actor_id()
    where target_access.organization_id = p_organization_id
      and target_access.actor_id = p_actor_id
      and (target_access.expires_at is null or target_access.expires_at > now())
      and (viewer_access.expires_at is null or viewer_access.expires_at > now())
      and legal_ops.is_staff_for_matter(target_access.matter_id)
  )
$$;

create function legal_ops.document_object_authorized(p_bucket_id text, p_name text)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from legal_ops.documents d
    where d.storage_bucket = p_bucket_id and d.storage_path = p_name
      and d.status = 'uploaded' and d.deleted_at is null
      and d.storage_path ~ ('^organizations/' || d.organization_id::text || '/clients/' || d.client_id::text || '/matters/' || d.matter_id::text || '/' || d.document_type || '/' || d.id::text || '-[^/]+$')
      and legal_ops.can_access_matter(d.matter_id)
  )
$$;

-- Only a writer with matter-level write access may create, replace, or remove
-- a pending upload. Uploaded objects are immutable through user Storage APIs:
-- a new document/version must be registered instead. This prevents metadata
-- checksums and version history from being silently invalidated.
create function legal_ops.document_object_pending_write_authorized(p_bucket_id text, p_name text)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from legal_ops.documents d
    where d.storage_bucket = p_bucket_id and d.storage_path = p_name
      and d.status = 'pending' and d.deleted_at is null
      and d.storage_path ~ ('^organizations/' || d.organization_id::text || '/clients/' || d.client_id::text || '/matters/' || d.matter_id::text || '/' || d.document_type || '/' || d.id::text || '-[^/]+$')
      and legal_ops.has_permission(d.organization_id, 'documents.write')
      and legal_ops.can_write_matter(d.matter_id)
  )
$$;

-- Storage RLS intentionally keeps pending objects unreadable, including to the
-- uploader. Finalization still needs to prove that the exact registered object
-- exists, so this private helper performs that narrow check only after proving
-- the caller can write the document's matter.
create function legal_ops.pending_document_object_exists(p_document_id uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1
    from legal_ops.documents d
    join storage.objects o on o.bucket_id = d.storage_bucket and o.name = d.storage_path
    where d.id = p_document_id and d.status = 'pending' and d.deleted_at is null
      and legal_ops.has_permission(d.organization_id, 'documents.write')
      and legal_ops.can_write_matter(d.matter_id)
  )
$$;

-- Storage keeps object size and MIME type in metadata. This helper exposes
-- only the metadata for the exact pending object after the same narrow
-- writer/matter authorization used by finalization; it never returns bytes.
create function legal_ops.pending_document_object_metadata(p_document_id uuid)
returns jsonb language sql stable security definer set search_path = '' as $$
  select o.metadata
    from legal_ops.documents d
    join storage.objects o on o.bucket_id = d.storage_bucket and o.name = d.storage_path
   where d.id = p_document_id and d.status = 'pending' and d.deleted_at is null
     and legal_ops.has_permission(d.organization_id, 'documents.write')
     and legal_ops.can_write_matter(d.matter_id)
$$;

create function legal_ops.assert_org_permission(p_organization_id uuid, p_permission_slug text)
returns void language plpgsql stable security definer set search_path = '' as $$
begin
  if (select auth.uid()) is null or not legal_ops.has_permission(p_organization_id, p_permission_slug) then
    raise exception 'not authorized' using errcode = '42501';
  end if;
end
$$;

-- Operator-only bootstrap. Do not grant this function to API roles; execute it
-- directly as a database operator after a real auth.users row exists.
create function legal_ops.bootstrap_initial_owner(p_auth_user_id uuid, p_organization_slug text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_org uuid; v_actor uuid; v_role uuid;
begin
  select id into v_org from legal_ops.organizations where slug = p_organization_slug and deleted_at is null;
  select id into v_role from legal_ops.roles where slug = 'owner-managing-lawyer';
  if v_org is null or v_role is null or not exists (select 1 from auth.users where id = p_auth_user_id) then
    raise exception 'bootstrap prerequisites missing' using errcode = '22023';
  end if;
  insert into legal_ops.actors (auth_user_id, email)
  select id, email from auth.users where id = p_auth_user_id
  on conflict (auth_user_id) do update set email = excluded.email, updated_at = now() returning id into v_actor;
  insert into legal_ops.organization_memberships (organization_id, actor_id, role_id, status)
  values (v_org, v_actor, v_role, 'active')
  on conflict (organization_id, actor_id) do update set role_id = excluded.role_id, status = 'active', updated_at = now();
  return v_actor;
end
$$;

create function legal_ops.accept_invitation_for_current_user(p_invitation_token text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_invitation legal_ops.invitations%rowtype; v_auth_user_id uuid; v_email text; v_actor_id uuid; v_membership legal_ops.organization_memberships%rowtype;
begin
  v_auth_user_id := (select auth.uid());
  v_email := lower(nullif((select auth.jwt() ->> 'email'), ''));
  if v_auth_user_id is null or v_email is null or length(coalesce(p_invitation_token, '')) < 24 then raise exception 'invalid, expired, or consumed invitation' using errcode = '42501'; end if;
  select * into v_invitation from legal_ops.invitations where invitation_token_hash = encode(extensions.digest(p_invitation_token, 'sha256'), 'hex') and status = 'pending' and expires_at > now() and lower(email) = v_email for update;
  if not found then raise exception 'invalid, expired, or consumed invitation' using errcode = '42501'; end if;
  if not exists (select 1 from auth.users where id = v_auth_user_id) then raise exception 'authenticated user no longer exists' using errcode = '42501'; end if;
  insert into legal_ops.actors (auth_user_id, email) values (v_auth_user_id, v_email) on conflict (auth_user_id) do update set email = excluded.email, updated_at = now() returning id into v_actor_id;
  select * into v_membership from legal_ops.organization_memberships where organization_id = v_invitation.organization_id and actor_id = v_actor_id for update;
  if found and v_membership.status in ('suspended', 'revoked') and v_membership.revoked_at is not null and v_invitation.created_at <= v_membership.revoked_at then
    update legal_ops.invitations set status = 'revoked' where id = v_invitation.id;
    raise exception 'invalid, expired, or consumed invitation' using errcode = '42501';
  end if;
  insert into legal_ops.organization_memberships (organization_id, actor_id, role_id, status) values (v_invitation.organization_id, v_actor_id, v_invitation.role_id, 'active') on conflict (organization_id, actor_id) do update set role_id = excluded.role_id, status = 'active', revoked_at = null, updated_at = now();
  update legal_ops.invitations set status = 'accepted', accepted_at = now() where id = v_invitation.id;
  return jsonb_build_object('organization_id', v_invitation.organization_id, 'role_id', v_invitation.role_id, 'actor_id', v_actor_id);
end
$$;

-- Server-only audit writer. The service caller supplies a user Auth ID that the
-- server has already verified; this helper resolves the actor and validates the
-- mapped session/matter/organization relationship before inserting anything.
create function legal_ops.record_server_agent_action(p_actor_auth_user_id uuid, p_dashboard_session_id uuid, p_action_type text, p_status text, p_matter_id uuid default null, p_result_metadata jsonb default '{}'::jsonb, p_idempotency_key text default null, p_origin text default 'user_requested')
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_id uuid; v_actor uuid; v_org uuid; v_session legal_ops.dashboard_sessions%rowtype;
begin
  if p_status not in ('requested', 'running', 'succeeded', 'failed', 'denied') or p_origin not in ('user_requested', 'autonomous') or nullif(trim(p_action_type), '') is null then raise exception 'invalid server agent action input' using errcode = '22023'; end if;
  select id into v_actor from legal_ops.actors where auth_user_id = p_actor_auth_user_id and status = 'active' and deleted_at is null;
  if v_actor is null then raise exception 'verified actor is not active' using errcode = '42501'; end if;
  select * into v_session from legal_ops.dashboard_sessions where id = p_dashboard_session_id and actor_id = v_actor and status = 'active';
  if not found then raise exception 'dashboard session is not authorized for this server action' using errcode = '42501'; end if;
  if v_session.matter_id is distinct from p_matter_id then raise exception 'dashboard session is not authorized for this server action' using errcode = '42501'; end if;
  v_org := v_session.organization_id;
  insert into legal_ops.agent_actions (organization_id, actor_id, matter_id, dashboard_session_id, action_type, status, origin, request_metadata, result_metadata, idempotency_key)
  values (v_org, v_actor, p_matter_id, p_dashboard_session_id, trim(p_action_type), p_status, p_origin, '{}'::jsonb, coalesce(p_result_metadata, '{}'::jsonb), p_idempotency_key)
  on conflict (organization_id, idempotency_key) where idempotency_key is not null do update set result_metadata = excluded.result_metadata, status = excluded.status, origin = excluded.origin, completed_at = case when excluded.status in ('succeeded','failed','denied') then now() else null end
  returning id into v_id;
  return v_id;
end
$$;

-- Immutable audit attribution runs in the database. It derives the actor from
-- Auth at execution time and records no mutable business payload.
create function legal_ops.audit_mutation()
returns trigger language plpgsql security definer set search_path = '' as $$
declare v_row jsonb; v_actor uuid; v_org uuid; v_matter uuid;
begin
  v_row := to_jsonb(case when tg_op = 'DELETE' then old else new end);
  v_actor := legal_ops.current_actor_id();
  v_org := nullif(v_row ->> 'organization_id', '')::uuid;
  v_matter := nullif(v_row ->> 'matter_id', '')::uuid;
  insert into legal_ops.audit_events (organization_id, actor_id, matter_id, event_type, entity_type, entity_id, provenance)
  values (v_org, v_actor, v_matter, lower(tg_table_name || '.' || tg_op), tg_table_name, (v_row ->> 'id')::uuid, jsonb_build_object('operation', tg_op, 'source', 'dashboard_or_api'));
  return case when tg_op = 'DELETE' then old else new end;
end
$$;

create function legal_ops.record_matter_status_change()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.status is distinct from old.status then
    insert into legal_ops.matter_status_history (organization_id, matter_id, from_status, to_status, changed_by_actor_id, source)
    values (new.organization_id, new.id, old.status, new.status, legal_ops.current_actor_id(), 'dashboard_or_api');
  end if;
  return new;
end
$$;

create trigger audit_clients after insert or update or delete on legal_ops.clients for each row execute function legal_ops.audit_mutation();
create trigger audit_matters after insert or update or delete on legal_ops.matters for each row execute function legal_ops.audit_mutation();
create trigger audit_tasks after insert or update or delete on legal_ops.tasks for each row execute function legal_ops.audit_mutation();
create trigger audit_deadlines after insert or update or delete on legal_ops.deadlines for each row execute function legal_ops.audit_mutation();
create trigger audit_notes after insert or update or delete on legal_ops.notes for each row execute function legal_ops.audit_mutation();
create trigger audit_documents after insert or update or delete on legal_ops.documents for each row execute function legal_ops.audit_mutation();
create trigger audit_consultations after insert or update or delete on legal_ops.consultations for each row execute function legal_ops.audit_mutation();
create trigger matter_status_history_after_update after update of status on legal_ops.matters for each row execute function legal_ops.record_matter_status_change();

revoke all on all functions in schema legal_ops from public, anon;
grant usage on schema legal_ops to authenticated;
grant execute on function legal_ops.current_actor_id(), legal_ops.is_org_member(uuid), legal_ops.has_permission(uuid, text), legal_ops.can_access_org(uuid), legal_ops.can_access_client(uuid), legal_ops.can_access_matter(uuid), legal_ops.can_write_matter(uuid), legal_ops.is_staff_for_matter(uuid), legal_ops.can_read_shared_matter_staff(uuid, uuid), legal_ops.document_object_authorized(text, text), legal_ops.document_object_pending_write_authorized(text, text), legal_ops.pending_document_object_exists(uuid), legal_ops.pending_document_object_metadata(uuid), legal_ops.assert_org_permission(uuid, text), legal_ops.accept_invitation_for_current_user(text) to authenticated;
grant execute on function legal_ops.record_server_agent_action(uuid, uuid, text, text, uuid, jsonb, text, text) to service_role;
revoke all on function legal_ops.bootstrap_initial_owner(uuid, text) from public, anon, authenticated;

do $revoke_rls_auto_enable$
declare p record;
begin
  for p in select n.nspname, pg_get_function_identity_arguments(pr.oid) args from pg_proc pr join pg_namespace n on n.oid = pr.pronamespace where n.nspname = 'public' and pr.proname = 'rls_auto_enable'
  loop
    execute format('revoke execute on function %I.%I(%s) from public, anon, authenticated', p.nspname, 'rls_auto_enable', p.args);
  end loop;
end
$revoke_rls_auto_enable$;

-- RLS is forced even for a table owner. Default-deny is intentional; the small
-- policy groups below then opt in only verified access paths.
do $rls$
declare t text;
begin
  foreach t in array array[
    'organizations','actors','roles','permissions','role_permissions','organization_memberships','clients','client_access','contacts','matter_types','matters','matter_access','matter_parties','matter_status_history','consultations','tasks','task_dependencies','deadlines','notes','work_events','documents','document_versions','document_links','document_requirements','document_checklists','dashboard_sessions','agent_actions','tool_runs','audit_events','automation_runs','integration_connections','external_identifiers','integration_health_events','invitations','sync_runs','webhook_events','sync_cursors'
  ] loop
    execute format('alter table legal_ops.%I enable row level security', t);
    execute format('alter table legal_ops.%I force row level security', t);
  end loop;
end
$rls$;

create policy organizations_read on legal_ops.organizations for select to authenticated using (legal_ops.can_access_org(id));
create policy actors_read_self on legal_ops.actors for select to authenticated using (auth_user_id = (select auth.uid()));
create policy actors_read_authorized_members on legal_ops.actors for select to authenticated using (exists (select 1 from legal_ops.organization_memberships target join legal_ops.organization_memberships viewer on viewer.organization_id = target.organization_id and viewer.actor_id = legal_ops.current_actor_id() and viewer.status = 'active' where target.actor_id = actors.id and target.status = 'active' and legal_ops.has_permission(target.organization_id, 'members.read')));
create policy actors_read_shared_matter_staff on legal_ops.actors for select to authenticated using (exists (select 1 from legal_ops.matter_access shared_access where shared_access.actor_id = actors.id and legal_ops.can_read_shared_matter_staff(shared_access.organization_id, actors.id)));
create policy actors_update_self on legal_ops.actors for update to authenticated using (auth_user_id = (select auth.uid())) with check (auth_user_id = (select auth.uid()));
create policy role_lookup_read on legal_ops.roles for select to authenticated using (exists (select 1 from legal_ops.organization_memberships m where m.actor_id = legal_ops.current_actor_id() and m.status = 'active'));
create policy permission_lookup_read on legal_ops.permissions for select to authenticated using (exists (select 1 from legal_ops.organization_memberships m where m.actor_id = legal_ops.current_actor_id() and m.status = 'active'));
create policy role_permission_read on legal_ops.role_permissions for select to authenticated using (exists (select 1 from legal_ops.organization_memberships m where m.actor_id = legal_ops.current_actor_id() and m.status = 'active'));
create policy membership_read on legal_ops.organization_memberships for select to authenticated using (actor_id = legal_ops.current_actor_id() or legal_ops.has_permission(organization_id, 'members.read'));
create policy membership_read_shared_matter_staff on legal_ops.organization_memberships for select to authenticated using (status = 'active' and legal_ops.can_read_shared_matter_staff(organization_id, actor_id));
create policy membership_write on legal_ops.organization_memberships for all to authenticated using (legal_ops.has_permission(organization_id, 'members.manage')) with check (legal_ops.has_permission(organization_id, 'members.manage'));

create policy client_read on legal_ops.clients for select to authenticated using (deleted_at is null and legal_ops.can_access_client(id));
create policy client_insert on legal_ops.clients for insert to authenticated with check (legal_ops.has_permission(organization_id, 'clients.create') and created_by_actor_id = legal_ops.current_actor_id());
create policy client_update on legal_ops.clients for update to authenticated using (legal_ops.can_access_client(id) and legal_ops.has_permission(organization_id, 'clients.write')) with check (legal_ops.has_permission(organization_id, 'clients.write'));
create policy client_access_read on legal_ops.client_access for select to authenticated using (actor_id = legal_ops.current_actor_id() or legal_ops.has_permission(organization_id, 'access.manage'));
create policy client_access_write on legal_ops.client_access for all to authenticated using (legal_ops.has_permission(organization_id, 'access.manage')) with check (legal_ops.has_permission(organization_id, 'access.manage'));
create policy contacts_read on legal_ops.contacts for select to authenticated using (deleted_at is null and legal_ops.can_access_client(client_id));
create policy contacts_write on legal_ops.contacts for all to authenticated using (legal_ops.can_access_client(client_id) and legal_ops.has_permission(organization_id, 'clients.write')) with check (legal_ops.can_access_client(client_id) and legal_ops.has_permission(organization_id, 'clients.write'));
create policy matter_type_read on legal_ops.matter_types for select to authenticated using (organization_id is null or legal_ops.is_org_member(organization_id));
create policy matter_read on legal_ops.matters for select to authenticated using (deleted_at is null and legal_ops.can_access_matter(id));
create policy matter_insert on legal_ops.matters for insert to authenticated with check (legal_ops.has_permission(organization_id, 'matters.create') and legal_ops.can_access_client(client_id) and created_by_actor_id = legal_ops.current_actor_id());
create policy matter_update on legal_ops.matters for update to authenticated using (legal_ops.can_write_matter(id) and legal_ops.has_permission(organization_id, 'matters.write')) with check (legal_ops.can_write_matter(id) and legal_ops.has_permission(organization_id, 'matters.write'));
create policy matter_access_read on legal_ops.matter_access for select to authenticated using (actor_id = legal_ops.current_actor_id() or legal_ops.is_staff_for_matter(matter_id));
create policy matter_access_write on legal_ops.matter_access for all to authenticated using (legal_ops.has_permission(organization_id, 'access.manage') or legal_ops.has_permission(organization_id, 'matters.create')) with check (legal_ops.has_permission(organization_id, 'access.manage') or legal_ops.has_permission(organization_id, 'matters.create'));

do $matter_read_policies$
declare t text;
begin
  foreach t in array array['matter_parties','matter_status_history','document_requirements','document_checklists'] loop
    execute format('create policy %I on legal_ops.%I for select to authenticated using (legal_ops.can_access_matter(matter_id))', t || '_read', t);
  end loop;
  foreach t in array array['matter_parties','matter_status_history','document_requirements','document_checklists'] loop
    execute format('create policy %I on legal_ops.%I for all to authenticated using (legal_ops.can_write_matter(matter_id) and legal_ops.has_permission(organization_id, ''matters.write'')) with check (legal_ops.can_write_matter(matter_id) and legal_ops.has_permission(organization_id, ''matters.write''))', t || '_write', t);
  end loop;
end
$matter_read_policies$;

create policy consultations_read on legal_ops.consultations for select to authenticated using ((matter_id is not null and legal_ops.can_access_matter(matter_id)) or (matter_id is null and legal_ops.can_access_client(client_id)));
create policy consultations_write on legal_ops.consultations for all to authenticated using (legal_ops.has_permission(organization_id, 'consultations.write') and ((matter_id is not null and legal_ops.can_write_matter(matter_id)) or (matter_id is null and legal_ops.can_access_client(client_id)))) with check (legal_ops.has_permission(organization_id, 'consultations.write') and ((matter_id is not null and legal_ops.can_write_matter(matter_id)) or (matter_id is null and legal_ops.can_access_client(client_id))));
create policy tasks_read on legal_ops.tasks for select to authenticated using (deleted_at is null and ((matter_id is not null and legal_ops.can_access_matter(matter_id)) or (matter_id is null and legal_ops.can_access_client(client_id))));
create policy tasks_write on legal_ops.tasks for all to authenticated using (legal_ops.has_permission(organization_id, 'tasks.write') and ((matter_id is not null and legal_ops.can_write_matter(matter_id)) or (matter_id is null and legal_ops.can_access_client(client_id)))) with check (legal_ops.has_permission(organization_id, 'tasks.write') and ((matter_id is not null and legal_ops.can_write_matter(matter_id)) or (matter_id is null and legal_ops.can_access_client(client_id))));
create policy task_dependencies_read on legal_ops.task_dependencies for select to authenticated using (exists (select 1 from legal_ops.tasks t where t.id = task_id and legal_ops.can_access_matter(t.matter_id)));
create policy task_dependencies_write on legal_ops.task_dependencies for all to authenticated using (legal_ops.has_permission(organization_id, 'tasks.write')) with check (legal_ops.has_permission(organization_id, 'tasks.write'));
create policy deadlines_read on legal_ops.deadlines for select to authenticated using ((matter_id is not null and legal_ops.can_access_matter(matter_id)) or (matter_id is null and legal_ops.can_access_client(client_id)));
create policy deadlines_write on legal_ops.deadlines for all to authenticated using (legal_ops.has_permission(organization_id, 'deadlines.write') and ((matter_id is not null and legal_ops.can_write_matter(matter_id)) or (matter_id is null and legal_ops.can_access_client(client_id)))) with check (legal_ops.has_permission(organization_id, 'deadlines.write') and ((matter_id is not null and legal_ops.can_write_matter(matter_id)) or (matter_id is null and legal_ops.can_access_client(client_id))));
create policy notes_read on legal_ops.notes for select to authenticated using ((visibility = 'client_shared' and ((matter_id is not null and legal_ops.can_access_matter(matter_id)) or (matter_id is null and legal_ops.can_access_client(client_id)))) or (visibility = 'internal' and matter_id is not null and legal_ops.is_staff_for_matter(matter_id)));
create policy notes_write on legal_ops.notes for all to authenticated using (legal_ops.has_permission(organization_id, 'notes.write') and matter_id is not null and legal_ops.is_staff_for_matter(matter_id)) with check (legal_ops.has_permission(organization_id, 'notes.write') and matter_id is not null and legal_ops.is_staff_for_matter(matter_id));
create policy work_events_read on legal_ops.work_events for select to authenticated using (matter_id is not null and legal_ops.is_staff_for_matter(matter_id));
create policy work_events_write on legal_ops.work_events for all to authenticated using (legal_ops.has_permission(organization_id, 'work.write') and matter_id is not null and legal_ops.is_staff_for_matter(matter_id)) with check (legal_ops.has_permission(organization_id, 'work.write') and matter_id is not null and legal_ops.is_staff_for_matter(matter_id));
create policy documents_read on legal_ops.documents for select to authenticated using (deleted_at is null and legal_ops.can_access_matter(matter_id));
create policy documents_read_deleted_for_authorized_staff on legal_ops.documents for select to authenticated using (deleted_at is not null and legal_ops.is_staff_for_matter(matter_id) and legal_ops.has_permission(organization_id, 'documents.write'));
create policy documents_write on legal_ops.documents for all to authenticated using (legal_ops.has_permission(organization_id, 'documents.write') and legal_ops.can_write_matter(matter_id)) with check (legal_ops.has_permission(organization_id, 'documents.write') and legal_ops.can_write_matter(matter_id));
create policy document_versions_read on legal_ops.document_versions for select to authenticated using (exists (select 1 from legal_ops.documents d where d.id = document_id and legal_ops.can_access_matter(d.matter_id)));
create policy document_versions_write on legal_ops.document_versions for all to authenticated using (legal_ops.has_permission(organization_id, 'documents.write')) with check (legal_ops.has_permission(organization_id, 'documents.write'));
create policy document_links_read on legal_ops.document_links for select to authenticated using ((matter_id is not null and legal_ops.can_access_matter(matter_id)) or (client_id is not null and legal_ops.can_access_client(client_id)));
create policy document_links_write on legal_ops.document_links for all to authenticated using (legal_ops.has_permission(organization_id, 'documents.write')) with check (legal_ops.has_permission(organization_id, 'documents.write'));
create policy dashboard_sessions_read on legal_ops.dashboard_sessions for select to authenticated using (actor_id = legal_ops.current_actor_id() and (matter_id is null or legal_ops.can_access_matter(matter_id)));
create policy dashboard_sessions_write on legal_ops.dashboard_sessions for all to authenticated using (actor_id = legal_ops.current_actor_id() and (matter_id is null or legal_ops.can_access_matter(matter_id))) with check (actor_id = legal_ops.current_actor_id() and (matter_id is null or legal_ops.can_access_matter(matter_id)));
create policy agent_actions_read on legal_ops.agent_actions for select to authenticated using (actor_id = legal_ops.current_actor_id() and (matter_id is null or legal_ops.can_access_matter(matter_id)));
create policy agent_actions_write on legal_ops.agent_actions for all to authenticated using (actor_id = legal_ops.current_actor_id() and (matter_id is null or legal_ops.can_write_matter(matter_id))) with check (actor_id = legal_ops.current_actor_id() and (matter_id is null or legal_ops.can_write_matter(matter_id)));
create policy tool_runs_read on legal_ops.tool_runs for select to authenticated using (actor_id = legal_ops.current_actor_id() and (matter_id is null or legal_ops.can_access_matter(matter_id)));
create policy audit_events_read on legal_ops.audit_events for select to authenticated using ((matter_id is not null and legal_ops.is_staff_for_matter(matter_id)) or (matter_id is null and legal_ops.has_permission(organization_id, 'audit.read')));
create policy automation_runs_read on legal_ops.automation_runs for select to authenticated using (matter_id is not null and legal_ops.is_staff_for_matter(matter_id));
create policy integration_connections_read on legal_ops.integration_connections for select to authenticated using (legal_ops.has_permission(organization_id, 'integrations.manage'));
create policy integration_connections_write on legal_ops.integration_connections for all to authenticated using (legal_ops.has_permission(organization_id, 'integrations.manage')) with check (legal_ops.has_permission(organization_id, 'integrations.manage'));
create policy external_identifiers_read on legal_ops.external_identifiers for select to authenticated using (legal_ops.has_permission(organization_id, 'integrations.manage'));
create policy external_identifiers_write on legal_ops.external_identifiers for all to authenticated using (legal_ops.has_permission(organization_id, 'integrations.manage')) with check (legal_ops.has_permission(organization_id, 'integrations.manage'));
create policy integration_health_read on legal_ops.integration_health_events for select to authenticated using (legal_ops.has_permission(organization_id, 'integrations.manage'));
create policy integration_health_write on legal_ops.integration_health_events for all to authenticated using (legal_ops.has_permission(organization_id, 'integrations.manage')) with check (legal_ops.has_permission(organization_id, 'integrations.manage'));
create policy invitations_read on legal_ops.invitations for select to authenticated using (legal_ops.has_permission(organization_id, 'members.manage'));
create policy invitations_write on legal_ops.invitations for all to authenticated using (legal_ops.has_permission(organization_id, 'members.manage')) with check (legal_ops.has_permission(organization_id, 'members.manage'));
create policy sync_runs_read on legal_ops.sync_runs for select to authenticated using (legal_ops.has_permission(organization_id, 'integrations.manage'));
create policy sync_runs_write on legal_ops.sync_runs for all to authenticated using (legal_ops.has_permission(organization_id, 'integrations.manage')) with check (legal_ops.has_permission(organization_id, 'integrations.manage'));
create policy webhook_events_read on legal_ops.webhook_events for select to authenticated using (legal_ops.has_permission(organization_id, 'integrations.manage'));
create policy webhook_events_write on legal_ops.webhook_events for all to authenticated using (legal_ops.has_permission(organization_id, 'integrations.manage')) with check (legal_ops.has_permission(organization_id, 'integrations.manage'));
create policy sync_cursors_read on legal_ops.sync_cursors for select to authenticated using (legal_ops.has_permission(organization_id, 'integrations.manage'));
create policy sync_cursors_write on legal_ops.sync_cursors for all to authenticated using (legal_ops.has_permission(organization_id, 'integrations.manage')) with check (legal_ops.has_permission(organization_id, 'integrations.manage'));

-- `FOR ALL` also creates a permissive SELECT policy, which both duplicates the
-- dedicated read policy and makes every select evaluate an unrelated write
-- predicate. Replace each write policy with precise INSERT/UPDATE/DELETE
-- policies without changing its authorization expression.
do $action_specific_write_policies$
declare p record;
begin
  for p in select * from (values
    ('membership_write','organization_memberships','legal_ops.has_permission(organization_id, ''members.manage'')'),
    ('client_access_write','client_access','legal_ops.has_permission(organization_id, ''access.manage'')'),
    ('contacts_write','contacts','legal_ops.can_access_client(client_id) and legal_ops.has_permission(organization_id, ''clients.write'')'),
    ('matter_access_write','matter_access','legal_ops.has_permission(organization_id, ''access.manage'') or legal_ops.has_permission(organization_id, ''matters.create'')'),
    ('matter_parties_write','matter_parties','legal_ops.can_write_matter(matter_id) and legal_ops.has_permission(organization_id, ''matters.write'')'),
    ('matter_status_history_write','matter_status_history','legal_ops.can_write_matter(matter_id) and legal_ops.has_permission(organization_id, ''matters.write'')'),
    ('document_requirements_write','document_requirements','legal_ops.can_write_matter(matter_id) and legal_ops.has_permission(organization_id, ''matters.write'')'),
    ('document_checklists_write','document_checklists','legal_ops.can_write_matter(matter_id) and legal_ops.has_permission(organization_id, ''matters.write'')'),
    ('consultations_write','consultations','legal_ops.has_permission(organization_id, ''consultations.write'') and ((matter_id is not null and legal_ops.can_write_matter(matter_id)) or (matter_id is null and legal_ops.can_access_client(client_id)))'),
    ('tasks_write','tasks','legal_ops.has_permission(organization_id, ''tasks.write'') and ((matter_id is not null and legal_ops.can_write_matter(matter_id)) or (matter_id is null and legal_ops.can_access_client(client_id)))'),
    ('task_dependencies_write','task_dependencies','legal_ops.has_permission(organization_id, ''tasks.write'')'),
    ('deadlines_write','deadlines','legal_ops.has_permission(organization_id, ''deadlines.write'') and ((matter_id is not null and legal_ops.can_write_matter(matter_id)) or (matter_id is null and legal_ops.can_access_client(client_id)))'),
    ('notes_write','notes','legal_ops.has_permission(organization_id, ''notes.write'') and matter_id is not null and legal_ops.is_staff_for_matter(matter_id)'),
    ('work_events_write','work_events','legal_ops.has_permission(organization_id, ''work.write'') and matter_id is not null and legal_ops.is_staff_for_matter(matter_id)'),
    ('documents_write','documents','legal_ops.has_permission(organization_id, ''documents.write'') and legal_ops.can_write_matter(matter_id)'),
    ('document_versions_write','document_versions','legal_ops.has_permission(organization_id, ''documents.write'')'),
    ('document_links_write','document_links','legal_ops.has_permission(organization_id, ''documents.write'')'),
    ('dashboard_sessions_write','dashboard_sessions','actor_id = legal_ops.current_actor_id() and (matter_id is null or legal_ops.can_access_matter(matter_id))'),
    ('agent_actions_write','agent_actions','actor_id = legal_ops.current_actor_id() and (matter_id is null or legal_ops.can_write_matter(matter_id))'),
    ('integration_connections_write','integration_connections','legal_ops.has_permission(organization_id, ''integrations.manage'')'),
    ('external_identifiers_write','external_identifiers','legal_ops.has_permission(organization_id, ''integrations.manage'')'),
    ('integration_health_write','integration_health_events','legal_ops.has_permission(organization_id, ''integrations.manage'')'),
    ('invitations_write','invitations','legal_ops.has_permission(organization_id, ''members.manage'')'),
    ('sync_runs_write','sync_runs','legal_ops.has_permission(organization_id, ''integrations.manage'')'),
    ('webhook_events_write','webhook_events','legal_ops.has_permission(organization_id, ''integrations.manage'')'),
    ('sync_cursors_write','sync_cursors','legal_ops.has_permission(organization_id, ''integrations.manage'')')
  ) as policy(old_name, table_name, predicate) loop
    execute format('drop policy %I on legal_ops.%I', p.old_name, p.table_name);
    execute format('create policy %I on legal_ops.%I for insert to authenticated with check (%s)', p.old_name || '_insert', p.table_name, p.predicate);
    execute format('create policy %I on legal_ops.%I for update to authenticated using (%s) with check (%s)', p.old_name || '_update', p.table_name, p.predicate, p.predicate);
    execute format('create policy %I on legal_ops.%I for delete to authenticated using (%s)', p.old_name || '_delete', p.table_name, p.predicate);
  end loop;
end
$action_specific_write_policies$;

-- These read branches are deliberately disjunctive (self, authorized staff,
-- and client-safe shared staff), but a single policy avoids repeated RLS
-- evaluation while preserving every branch exactly.
drop policy actors_read_self on legal_ops.actors;
drop policy actors_read_authorized_members on legal_ops.actors;
drop policy actors_read_shared_matter_staff on legal_ops.actors;
create policy actors_read on legal_ops.actors for select to authenticated using (
  auth_user_id = (select auth.uid())
  or exists (select 1 from legal_ops.organization_memberships target join legal_ops.organization_memberships viewer on viewer.organization_id = target.organization_id and viewer.actor_id = legal_ops.current_actor_id() and viewer.status = 'active' where target.actor_id = actors.id and target.status = 'active' and legal_ops.has_permission(target.organization_id, 'members.read'))
  or exists (select 1 from legal_ops.matter_access shared_access where shared_access.actor_id = actors.id and legal_ops.can_read_shared_matter_staff(shared_access.organization_id, actors.id))
);
drop policy membership_read on legal_ops.organization_memberships;
drop policy membership_read_shared_matter_staff on legal_ops.organization_memberships;
create policy membership_read on legal_ops.organization_memberships for select to authenticated using (
  actor_id = legal_ops.current_actor_id()
  or legal_ops.has_permission(organization_id, 'members.read')
  or (status = 'active' and legal_ops.can_read_shared_matter_staff(organization_id, actor_id))
);
drop policy documents_read on legal_ops.documents;
drop policy documents_read_deleted_for_authorized_staff on legal_ops.documents;
create policy documents_read on legal_ops.documents for select to authenticated using (
  (deleted_at is null and legal_ops.can_access_matter(matter_id))
  or (deleted_at is not null and legal_ops.is_staff_for_matter(matter_id) and legal_ops.has_permission(organization_id, 'documents.write'))
);

-- Private buckets. Object names must match a registered document exactly, so
-- knowing a path/session id never conveys access.
insert into storage.buckets (id, name, public) values
  ('matter-documents', 'matter-documents', false),
  ('generated-work-product', 'generated-work-product', false),
  ('temporary-uploads', 'temporary-uploads', false)
on conflict (id) do update set public = false;

create policy caroline_document_object_select on storage.objects for select to authenticated using (bucket_id in ('matter-documents', 'generated-work-product', 'temporary-uploads') and legal_ops.document_object_authorized(bucket_id, name));
create policy caroline_document_object_insert on storage.objects for insert to authenticated with check (bucket_id in ('matter-documents', 'generated-work-product', 'temporary-uploads') and legal_ops.document_object_pending_write_authorized(bucket_id, name));
create policy caroline_document_object_update on storage.objects for update to authenticated using (bucket_id in ('matter-documents', 'generated-work-product', 'temporary-uploads') and legal_ops.document_object_pending_write_authorized(bucket_id, name)) with check (bucket_id in ('matter-documents', 'generated-work-product', 'temporary-uploads') and legal_ops.document_object_pending_write_authorized(bucket_id, name));
create policy caroline_document_object_delete on storage.objects for delete to authenticated using (bucket_id in ('matter-documents', 'generated-work-product', 'temporary-uploads') and legal_ops.document_object_pending_write_authorized(bucket_id, name));

-- Invoker API functions: callers still need both SQL privileges and RLS access.
create function dashboard_api.get_dashboard_summary()
returns jsonb language sql stable security invoker set search_path = '' as $$
 select jsonb_build_object(
   'active_clients', (select count(*) from legal_ops.clients where status = 'active'),
   'open_matters', (select count(*) from legal_ops.matters where status in ('intake','active','waiting_client','submitted')),
   'tasks_due', (select count(*) from legal_ops.tasks where status in ('open','in_progress','blocked') and due_at >= date_trunc('day', now()) and due_at < date_trunc('day', now()) + interval '1 day'),
   'overdue_tasks', (select count(*) from legal_ops.tasks where status in ('open','in_progress','blocked') and due_at < date_trunc('day', now())),
   'upcoming_deadlines', (select count(*) from legal_ops.deadlines where status = 'open' and due_at >= now() and due_at < now() + interval '30 days'),
   'waiting_documents', (select count(*) from legal_ops.document_requirements where status in ('missing','requested'))
 )
$$;
create function dashboard_api.get_user_clients()
returns jsonb language sql stable security invoker set search_path = '' as $$ select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'name', c.display_name, 'status', c.status) order by c.display_name), '[]'::jsonb) from legal_ops.clients c $$;
create function dashboard_api.get_user_matters()
returns jsonb language sql stable security invoker set search_path = '' as $$ select coalesce(jsonb_agg(jsonb_build_object('id', m.id, 'title', m.title, 'status', m.status, 'client_id', m.client_id, 'client_name', c.display_name, 'matter_type_id', mt.id, 'matter_type_name', mt.name, 'assigned_staff', case when legal_ops.is_staff_for_matter(m.id) then staff.assigned_staff else '[]'::jsonb end) order by m.updated_at desc), '[]'::jsonb) from legal_ops.matters m join legal_ops.clients c on c.id = m.client_id left join legal_ops.matter_types mt on mt.id = m.matter_type_id left join lateral (select coalesce(jsonb_agg(jsonb_build_object('actor_id', ma.actor_id, 'name', coalesce(a.display_name, 'Staff member'), 'access_level', ma.access_level) order by coalesce(a.display_name, 'Staff member'), ma.actor_id), '[]'::jsonb) assigned_staff from legal_ops.matter_access ma join legal_ops.actors a on a.id = ma.actor_id join legal_ops.organization_memberships om on om.organization_id = ma.organization_id and om.actor_id = ma.actor_id and om.status = 'active' join legal_ops.roles r on r.id = om.role_id and not r.is_client_role where ma.matter_id = m.id and (ma.expires_at is null or ma.expires_at > now())) staff on true $$;
create function dashboard_api.get_user_consultations()
returns jsonb language sql stable security invoker set search_path = '' as $$ select coalesce(jsonb_agg(jsonb_build_object('id', q.id, 'status', q.status, 'scheduled_for', q.scheduled_for, 'client_id', q.client_id, 'client_name', c.display_name, 'matter_id', q.matter_id, 'matter_title', m.title, 'assigned_actor_id', q.assigned_actor_id, 'assigned_to', a.display_name) order by q.scheduled_for nulls last, q.created_at desc), '[]'::jsonb) from legal_ops.consultations q join legal_ops.clients c on c.id = q.client_id left join legal_ops.matters m on m.id = q.matter_id left join legal_ops.actors a on a.id = q.assigned_actor_id $$;
create function dashboard_api.get_user_organizations()
returns jsonb language sql stable security invoker set search_path = '' as $$ select coalesce(jsonb_agg(jsonb_build_object('id', o.id, 'name', o.name, 'slug', o.slug, 'role_slug', r.slug, 'role_name', r.name) order by o.name, o.id), '[]'::jsonb) from legal_ops.organization_memberships om join legal_ops.organizations o on o.id = om.organization_id join legal_ops.roles r on r.id = om.role_id where om.actor_id = legal_ops.current_actor_id() and om.status = 'active' and o.deleted_at is null $$;
create function dashboard_api.get_user_documents()
returns jsonb language sql stable security invoker set search_path = '' as $$ select coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'name', d.title, 'document_type', d.document_type, 'status', d.status, 'confidentiality', d.confidentiality, 'original_filename', d.original_filename, 'mime_type', d.mime_type, 'byte_size', d.byte_size, 'checksum', d.checksum, 'received_at', d.received_at, 'matter_id', d.matter_id, 'matter_title', m.title, 'client_id', d.client_id, 'client_name', c.display_name, 'document_requirement_id', d.document_requirement_id, 'current_version', case when v.id is null then null else jsonb_build_object('id', v.id, 'version_number', v.version_number, 'checksum', v.checksum, 'created_at', v.created_at) end, 'version_history', vh.version_history) order by d.updated_at desc), '[]'::jsonb) from legal_ops.documents d join legal_ops.matters m on m.id = d.matter_id join legal_ops.clients c on c.id = d.client_id left join legal_ops.document_versions v on v.id = d.current_version_id left join lateral (select coalesce(jsonb_agg(jsonb_build_object('id', dv.id, 'version_number', dv.version_number, 'filename', dv.original_filename, 'mime_type', dv.mime_type, 'byte_size', dv.byte_size, 'checksum', dv.checksum, 'created_at', dv.created_at) order by dv.version_number desc, dv.created_at desc), '[]'::jsonb) as version_history from legal_ops.document_versions dv where dv.document_id = d.id) vh on true where d.deleted_at is null $$;
create function dashboard_api.get_deleted_documents()
returns jsonb language sql stable security invoker set search_path = '' as $$ select coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'name', d.title, 'document_type', d.document_type, 'deleted_at', d.deleted_at, 'matter_id', d.matter_id) order by d.deleted_at desc), '[]'::jsonb) from legal_ops.documents d where d.deleted_at is not null $$;
create function dashboard_api.get_users_and_access()
returns jsonb language sql stable security invoker set search_path = '' as $$ select coalesce(jsonb_agg(jsonb_build_object('membership_id', om.id, 'organization_id', om.organization_id, 'organization_name', o.name, 'actor_id', a.id, 'display_name', coalesce(a.display_name, a.email), 'email', a.email, 'membership_status', om.status, 'role', r.name, 'role_slug', r.slug, 'client_grants', coalesce(ca.grants, '[]'::jsonb), 'matter_grants', coalesce(ma.grants, '[]'::jsonb)) order by o.name, coalesce(a.display_name, a.email)), '[]'::jsonb) from legal_ops.organization_memberships om join legal_ops.organizations o on o.id = om.organization_id join legal_ops.actors a on a.id = om.actor_id join legal_ops.roles r on r.id = om.role_id left join lateral (select jsonb_agg(jsonb_build_object('client_id', x.client_id, 'access_level', x.access_level, 'expires_at', x.expires_at)) grants from legal_ops.client_access x where x.actor_id = om.actor_id and x.organization_id = om.organization_id) ca on true left join lateral (select jsonb_agg(jsonb_build_object('matter_id', x.matter_id, 'access_level', x.access_level, 'expires_at', x.expires_at)) grants from legal_ops.matter_access x where x.actor_id = om.actor_id and x.organization_id = om.organization_id) ma on true where legal_ops.has_permission(om.organization_id, 'members.manage') $$;
create function dashboard_api.get_client_workspace(p_client_id uuid)
returns jsonb language sql stable security invoker set search_path = '' as $$ select jsonb_build_object('client', (select jsonb_build_object('id', c.id, 'name', c.display_name, 'status', c.status) from legal_ops.clients c where c.id = p_client_id), 'matters', (select coalesce(jsonb_agg(jsonb_build_object('id', m.id, 'reference_number', m.reference_number, 'title', m.title, 'status', m.status) order by m.updated_at desc), '[]'::jsonb) from legal_ops.matters m where m.client_id = p_client_id), 'tasks', (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'title', t.title, 'status', t.status, 'due_at', t.due_at, 'matter_id', t.matter_id) order by t.due_at nulls last), '[]'::jsonb) from legal_ops.tasks t where t.client_id = p_client_id), 'readiness', (select coalesce(jsonb_agg(jsonb_build_object('id', dr.id, 'name', dr.document_type, 'status', dr.status, 'matter_id', dr.matter_id) order by dr.due_at nulls last), '[]'::jsonb) from legal_ops.document_requirements dr join legal_ops.matters m on m.id = dr.matter_id where m.client_id = p_client_id), 'activity', (select coalesce(jsonb_agg(jsonb_build_object('id', ae.id, 'title', ae.event_type, 'occurred_at', ae.occurred_at, 'matter_id', ae.matter_id) order by ae.occurred_at desc), '[]'::jsonb) from legal_ops.audit_events ae join legal_ops.matters m on m.id = ae.matter_id where m.client_id = p_client_id), 'assigned_staff', (select coalesce(jsonb_agg(jsonb_build_object('matter_id', entry->'id', 'staff', entry->'assigned_staff')), '[]'::jsonb) from jsonb_array_elements(dashboard_api.get_user_matters()) entry where (entry->>'client_id')::uuid = p_client_id), 'access_summary', (select jsonb_build_object('client_grant', ca.access_level, 'matter_grants', coalesce(ma.count, 0)) from legal_ops.client_access ca left join lateral (select count(*) count from legal_ops.matter_access mx join legal_ops.matters mm on mm.id = mx.matter_id where mm.client_id = p_client_id and mx.actor_id = legal_ops.current_actor_id()) ma on true where ca.client_id = p_client_id and ca.actor_id = legal_ops.current_actor_id() limit 1)) $$;
create function dashboard_api.get_matter_workspace(p_matter_id uuid)
returns jsonb language sql stable security invoker set search_path = '' as $$ select jsonb_build_object('matter', (select jsonb_build_object('id', m.id, 'reference_number', m.reference_number, 'title', m.title, 'status', m.status, 'client_id', m.client_id, 'client_name', c.display_name) from legal_ops.matters m join legal_ops.clients c on c.id = m.client_id where m.id = p_matter_id), 'parties', (select coalesce(jsonb_agg(jsonb_build_object('id', mp.id, 'party_role', mp.party_role, 'name', coalesce(ct.full_name, mp.party_name), 'contact_id', mp.contact_id) order by mp.created_at), '[]'::jsonb) from legal_ops.matter_parties mp left join legal_ops.contacts ct on ct.id = mp.contact_id where mp.matter_id = p_matter_id), 'tasks', (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'title', t.title, 'status', t.status, 'priority', t.priority, 'blocker', t.blocker, 'due_at', t.due_at, 'assigned_actor_id', t.assigned_actor_id, 'assigned_to', a.display_name) order by t.due_at nulls last), '[]'::jsonb) from legal_ops.tasks t left join legal_ops.actors a on a.id = t.assigned_actor_id where t.matter_id = p_matter_id), 'deadlines', (select coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'title', d.title, 'status', d.status, 'due_at', d.due_at) order by d.due_at), '[]'::jsonb) from legal_ops.deadlines d where d.matter_id = p_matter_id), 'notes', (select coalesce(jsonb_agg(jsonb_build_object('id', n.id, 'body', n.body, 'visibility', n.visibility, 'created_at', n.created_at, 'created_by_actor_id', n.created_by_actor_id) order by n.created_at desc), '[]'::jsonb) from legal_ops.notes n where n.matter_id = p_matter_id), 'timeline', (select coalesce(jsonb_agg(jsonb_build_object('id', ae.id, 'title', ae.event_type, 'entity_type', ae.entity_type, 'entity_id', ae.entity_id, 'occurred_at', ae.occurred_at) order by ae.occurred_at desc), '[]'::jsonb) from legal_ops.audit_events ae where ae.matter_id = p_matter_id), 'caroline_actions', (select coalesce(jsonb_agg(jsonb_build_object('id', aa.id, 'title', aa.action_type, 'status', aa.status, 'occurred_at', aa.created_at) order by aa.created_at desc), '[]'::jsonb) from legal_ops.agent_actions aa where aa.matter_id = p_matter_id), 'documents', (select coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'name', d.title, 'document_type', d.document_type, 'status', d.status, 'current_version', case when v.id is null then null else jsonb_build_object('id', v.id, 'version_number', v.version_number, 'checksum', v.checksum) end, 'version_history', vh.version_history) order by d.updated_at desc), '[]'::jsonb) from legal_ops.documents d left join legal_ops.document_versions v on v.id = d.current_version_id left join lateral (select coalesce(jsonb_agg(jsonb_build_object('id', dv.id, 'version_number', dv.version_number, 'filename', dv.original_filename, 'mime_type', dv.mime_type, 'byte_size', dv.byte_size, 'checksum', dv.checksum, 'created_at', dv.created_at) order by dv.version_number desc, dv.created_at desc), '[]'::jsonb) as version_history from legal_ops.document_versions dv where dv.document_id = d.id) vh on true where d.matter_id = p_matter_id and d.deleted_at is null)) $$;
create function dashboard_api.get_open_tasks()
returns jsonb language sql stable security invoker set search_path = '' as $$ select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'title', t.title, 'status', t.status, 'priority', t.priority, 'blocker', t.blocker, 'due_at', t.due_at, 'matter_id', t.matter_id, 'matter_title', m.title, 'client_id', t.client_id, 'client_name', c.display_name, 'assigned_actor_id', t.assigned_actor_id, 'assigned_to', a.display_name) order by t.due_at nulls last), '[]'::jsonb) from legal_ops.tasks t left join legal_ops.matters m on m.id = t.matter_id left join legal_ops.clients c on c.id = t.client_id left join legal_ops.actors a on a.id = t.assigned_actor_id where t.status in ('open','in_progress','blocked') $$;
create function dashboard_api.get_upcoming_deadlines()
returns jsonb language sql stable security invoker set search_path = '' as $$ select coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'title', d.title, 'status', d.status, 'due_at', d.due_at, 'matter_name', m.title) order by d.due_at), '[]'::jsonb) from legal_ops.deadlines d left join legal_ops.matters m on m.id = d.matter_id where d.status = 'open' $$;
create function dashboard_api.get_document_readiness(p_matter_id uuid default null)
returns jsonb language sql stable security invoker set search_path = '' as $$ select coalesce(jsonb_agg(jsonb_build_object('id', r.id, 'name', r.document_type, 'document_type', r.document_type, 'required', r.required, 'status', r.status, 'due_at', r.due_at, 'matter_id', r.matter_id, 'document_id', d.id, 'document_status', d.status) order by r.due_at nulls last, r.created_at), '[]'::jsonb) from legal_ops.document_requirements r left join legal_ops.documents d on d.document_requirement_id = r.id and d.deleted_at is null where p_matter_id is null or r.matter_id = p_matter_id $$;
create function dashboard_api.get_recent_caroline_actions()
returns jsonb language sql stable security invoker set search_path = '' as $$ select coalesce(jsonb_agg(jsonb_build_object('id', aa.id, 'title', aa.action_type, 'action_type', aa.action_type, 'status', aa.status, 'result_status', aa.status, 'origin', aa.origin, 'occurred_at', aa.created_at, 'actor_id', aa.actor_id, 'actor_name', coalesce(a.display_name, a.email), 'matter_id', aa.matter_id, 'matter_title', m.title, 'dashboard_session_id', aa.dashboard_session_id, 'client_session_id', ds.client_session_id, 'has_error', aa.status = 'failed', 'tool_count', coalesce(tr.tool_count, 0), 'tool_names', coalesce(tr.tool_names, '[]'::jsonb)) order by aa.created_at desc), '[]'::jsonb) from legal_ops.agent_actions aa left join legal_ops.actors a on a.id = aa.actor_id left join legal_ops.matters m on m.id = aa.matter_id left join legal_ops.dashboard_sessions ds on ds.id = aa.dashboard_session_id left join lateral (select count(*)::integer tool_count, coalesce(jsonb_agg(distinct t.tool_name), '[]'::jsonb) tool_names from legal_ops.tool_runs t where t.agent_action_id = aa.id) tr on true $$;
create function dashboard_api.get_audit_timeline(p_matter_id uuid default null)
returns jsonb language sql stable security invoker set search_path = '' as $$ select coalesce(jsonb_agg(jsonb_build_object('id', a.id, 'title', a.event_type, 'occurred_at', a.occurred_at, 'entity_type', a.entity_type, 'entity_id', a.entity_id) order by a.occurred_at desc), '[]'::jsonb) from legal_ops.audit_events a where p_matter_id is null or a.matter_id = p_matter_id $$;

create function dashboard_api.create_client(p_organization_id uuid, p_display_name text, p_primary_email text default null)
returns uuid language plpgsql security invoker set search_path = '' as $$
declare v_id uuid;
begin
 perform legal_ops.assert_org_permission(p_organization_id, 'clients.create');
 insert into legal_ops.clients (organization_id, display_name, created_by_actor_id) values (p_organization_id, p_display_name, legal_ops.current_actor_id()) returning id into v_id;
 insert into legal_ops.client_access (organization_id, client_id, actor_id, access_level, granted_by_actor_id) values (p_organization_id, v_id, legal_ops.current_actor_id(), 'manage', legal_ops.current_actor_id());
 if p_primary_email is not null then insert into legal_ops.contacts (organization_id, client_id, full_name, email, created_by_actor_id) values (p_organization_id, v_id, p_display_name, p_primary_email, legal_ops.current_actor_id()); end if;
 return v_id;
end $$;
create function dashboard_api.create_matter(p_client_id uuid, p_reference_number text, p_title text, p_matter_type_id uuid default null)
returns uuid language plpgsql security invoker set search_path = '' as $$
declare v_id uuid; v_org uuid;
begin
 if nullif(trim(p_reference_number), '') is null then raise exception 'reference number is required' using errcode = '22023'; end if;
 if nullif(trim(p_title), '') is null then raise exception 'matter title is required' using errcode = '22023'; end if;
 select organization_id into v_org from legal_ops.clients where id = p_client_id;
 perform legal_ops.assert_org_permission(v_org, 'matters.create');
 if not legal_ops.can_access_client(p_client_id) then raise exception 'not authorized for client' using errcode = '42501'; end if;
 if p_matter_type_id is not null and not exists (select 1 from legal_ops.matter_types mt where mt.id = p_matter_type_id and mt.organization_id = v_org and mt.active) then raise exception 'invalid matter type for organization' using errcode = '22023'; end if;
 insert into legal_ops.matters (organization_id, client_id, matter_type_id, reference_number, title, created_by_actor_id) values (v_org, p_client_id, p_matter_type_id, trim(p_reference_number), trim(p_title), legal_ops.current_actor_id()) returning id into v_id;
 insert into legal_ops.matter_access (organization_id, matter_id, actor_id, access_level, granted_by_actor_id) values (v_org, v_id, legal_ops.current_actor_id(), 'manage', legal_ops.current_actor_id());
 return v_id;
end $$;
create function dashboard_api.create_task(p_matter_id uuid, p_title text, p_due_at timestamptz default null, p_assigned_actor_id uuid default null, p_blocker text default null, p_priority text default 'normal')
returns uuid language plpgsql security invoker set search_path = '' as $$ declare v_id uuid; v_org uuid; v_blocker text; v_priority text; begin select organization_id into v_org from legal_ops.matters where id = p_matter_id; perform legal_ops.assert_org_permission(v_org, 'tasks.write'); if nullif(trim(p_title), '') is null then raise exception 'task title is required' using errcode = '22023'; end if; v_blocker := nullif(trim(p_blocker), ''); v_priority := lower(trim(coalesce(p_priority, ''))); if v_priority not in ('low', 'normal', 'high', 'urgent') then raise exception 'invalid task priority' using errcode = '22023'; end if; if v_blocker is not null and length(v_blocker) not between 1 and 2000 then raise exception 'invalid blocker detail' using errcode = '22023'; end if; if p_assigned_actor_id is not null and not exists (select 1 from legal_ops.organization_memberships om where om.organization_id = v_org and om.actor_id = p_assigned_actor_id and om.status = 'active') then raise exception 'assignee is not an active organization member' using errcode = '22023'; end if; insert into legal_ops.tasks (organization_id, client_id, matter_id, title, status, priority, due_at, assigned_actor_id, blocker, created_by_actor_id) select v_org, client_id, id, trim(p_title), case when v_blocker is null then 'open' else 'blocked' end, v_priority, p_due_at, p_assigned_actor_id, v_blocker, legal_ops.current_actor_id() from legal_ops.matters where id = p_matter_id returning id into v_id; return v_id; end $$;
create function dashboard_api.update_task_status(p_task_id uuid, p_status text, p_blocker text default null)
returns void language plpgsql security invoker set search_path = '' as $$ declare v_existing_blocker text; v_blocker text; begin if p_status not in ('open', 'in_progress', 'blocked', 'completed', 'cancelled') then raise exception 'invalid task status' using errcode = '22023'; end if; select blocker into v_existing_blocker from legal_ops.tasks where id = p_task_id; if not found then raise exception 'task not found or not authorized' using errcode = '42501'; end if; v_blocker := case when p_status = 'blocked' then coalesce(nullif(trim(p_blocker), ''), v_existing_blocker) else null end; if p_status = 'blocked' and v_blocker is null then raise exception 'blocked tasks require blocker detail' using errcode = '22023'; end if; if v_blocker is not null and length(v_blocker) not between 1 and 2000 then raise exception 'invalid blocker detail' using errcode = '22023'; end if; update legal_ops.tasks set status = p_status, blocker = v_blocker, completed_at = case when p_status = 'completed' then now() else null end, updated_at = now() where id = p_task_id; if not found then raise exception 'task not found or not authorized' using errcode = '42501'; end if; end $$;
create function dashboard_api.create_deadline(p_matter_id uuid, p_title text, p_due_at timestamptz)
returns uuid language plpgsql security invoker set search_path = '' as $$ declare v_id uuid; v_title text; begin v_title := nullif(trim(p_title), ''); if v_title is null or length(v_title) > 500 then raise exception 'invalid deadline title' using errcode = '22023'; end if; if p_due_at is null then raise exception 'deadline due date is required' using errcode = '22023'; end if; insert into legal_ops.deadlines (organization_id, client_id, matter_id, title, due_at, created_by_actor_id) select organization_id, client_id, id, v_title, p_due_at, legal_ops.current_actor_id() from legal_ops.matters where id = p_matter_id returning id into v_id; if v_id is null then raise exception 'matter not found or not authorized' using errcode = '42501'; end if; return v_id; end $$;
create function dashboard_api.register_document(
  p_matter_id uuid,
  p_document_type text,
  p_title text,
  p_bucket text,
  p_filename text,
  p_mime_type text default null,
  p_byte_size bigint default null,
  p_checksum text default null,
  p_confidentiality text default 'confidential',
  p_requirement_id uuid default null
)
returns jsonb language plpgsql security invoker set search_path = '' as $$
declare v_id uuid; v_org uuid; v_client uuid; v_path text; v_filename text;
begin
  if p_document_type !~ '^[a-z0-9][a-z0-9_-]{1,62}$' then raise exception 'invalid document type' using errcode = '22023'; end if;
  if p_bucket not in ('matter-documents', 'generated-work-product', 'temporary-uploads') then raise exception 'invalid private bucket' using errcode = '22023'; end if;
  if nullif(trim(p_title), '') is null then raise exception 'document title is required' using errcode = '22023'; end if;
  v_filename := regexp_replace(coalesce(p_filename, ''), '[^A-Za-z0-9._-]', '_', 'g');
  if length(v_filename) not between 1 and 255 or v_filename in ('.', '..') then raise exception 'invalid filename' using errcode = '22023'; end if;
  if p_byte_size is not null and p_byte_size < 0 then raise exception 'invalid byte size' using errcode = '22023'; end if;
  if p_confidentiality not in ('restricted', 'confidential', 'client_shared') then raise exception 'invalid confidentiality' using errcode = '22023'; end if;
  select organization_id, client_id into v_org, v_client from legal_ops.matters where id = p_matter_id;
  if v_org is null then raise exception 'matter not found or not authorized' using errcode = '42501'; end if;
  perform legal_ops.assert_org_permission(v_org, 'documents.write');
  if p_requirement_id is not null and not exists (select 1 from legal_ops.document_requirements r where r.id = p_requirement_id and r.organization_id = v_org and r.matter_id = p_matter_id and r.document_type = p_document_type) then raise exception 'document requirement does not match this matter and document type' using errcode = '22023'; end if;
  v_id := gen_random_uuid();
  v_path := 'organizations/' || v_org || '/clients/' || v_client || '/matters/' || p_matter_id || '/' || p_document_type || '/' || v_id || '-' || v_filename;
  insert into legal_ops.documents (id, organization_id, client_id, matter_id, document_type, title, original_filename, mime_type, byte_size, checksum, confidentiality, storage_bucket, storage_path, status, created_by_actor_id, document_requirement_id)
  values (v_id, v_org, v_client, p_matter_id, p_document_type, trim(p_title), v_filename, p_mime_type, p_byte_size, p_checksum, p_confidentiality, p_bucket, v_path, 'pending', legal_ops.current_actor_id(), p_requirement_id);
  return jsonb_build_object('id', v_id, 'storage_path', v_path, 'bucket', p_bucket, 'upload_status', 'pending', 'document_requirement_id', p_requirement_id);
end $$;
create function dashboard_api.finalize_document_upload(p_document_id uuid)
returns jsonb language plpgsql security invoker set search_path = '' as $$
declare d legal_ops.documents%rowtype; v_version_id uuid; v_storage_metadata jsonb; v_storage_size bigint; v_storage_mime_type text;
begin
  select * into d from legal_ops.documents where id = p_document_id for update;
  if not found then raise exception 'document not found or not authorized' using errcode = '42501'; end if;
  perform legal_ops.assert_org_permission(d.organization_id, 'documents.write');
  if d.status = 'uploaded' then return jsonb_build_object('id', d.id, 'storage_path', d.storage_path, 'bucket', d.storage_bucket, 'version_id', d.current_version_id, 'upload_status', 'uploaded'); end if;
  if d.status <> 'pending' or not legal_ops.pending_document_object_exists(d.id) then raise exception 'matching private object is not available' using errcode = '42501'; end if;
  v_storage_metadata := legal_ops.pending_document_object_metadata(d.id);
  if d.byte_size is not null then
    if nullif(v_storage_metadata ->> 'size', '') is null then raise exception 'uploaded object metadata is missing size' using errcode = '22023'; end if;
    begin v_storage_size := (v_storage_metadata ->> 'size')::bigint; exception when invalid_text_representation or numeric_value_out_of_range then raise exception 'uploaded object metadata has an invalid size' using errcode = '22023'; end;
    if v_storage_size <> d.byte_size then raise exception 'uploaded object size does not match registered document' using errcode = '22023'; end if;
  end if;
  if d.mime_type is not null then
    if nullif(v_storage_metadata ->> 'mimetype', '') is null then raise exception 'uploaded object metadata is missing MIME type' using errcode = '22023'; end if;
    v_storage_mime_type := v_storage_metadata ->> 'mimetype';
    if v_storage_mime_type <> d.mime_type then raise exception 'uploaded object MIME type does not match registered document' using errcode = '22023'; end if;
  end if;
  -- Checksums remain caller-computed metadata: Storage metadata proves neither
  -- the object bytes nor a SHA-256 digest, so this function does not claim to
  -- verify d.checksum.
  insert into legal_ops.document_versions (organization_id, document_id, version_number, storage_bucket, storage_path, original_filename, mime_type, byte_size, checksum, created_by_actor_id)
  values (d.organization_id, d.id, 1, d.storage_bucket, d.storage_path, d.original_filename, d.mime_type, d.byte_size, d.checksum, legal_ops.current_actor_id()) returning id into v_version_id;
  update legal_ops.documents set status = 'uploaded', uploaded_by_actor_id = legal_ops.current_actor_id(), received_at = now(), current_version_id = v_version_id, updated_at = now() where id = d.id;
  update legal_ops.document_requirements set status = 'received', updated_at = now() where id = d.document_requirement_id and status in ('missing', 'requested');
  return jsonb_build_object('id', d.id, 'storage_path', d.storage_path, 'bucket', d.storage_bucket, 'version_id', v_version_id, 'upload_status', 'uploaded');
end $$;
create function dashboard_api.soft_delete_document(p_document_id uuid)
returns void language plpgsql security invoker set search_path = '' as $$
begin
  update legal_ops.documents set deleted_at = now(), updated_at = now() where id = p_document_id and deleted_at is null;
  if not found then raise exception 'document not found or not authorized' using errcode = '42501'; end if;
end $$;
create function dashboard_api.restore_document(p_document_id uuid)
returns void language plpgsql security invoker set search_path = '' as $$
begin
  update legal_ops.documents set deleted_at = null, updated_at = now() where id = p_document_id and deleted_at is not null;
  if not found then raise exception 'document not found or not authorized' using errcode = '42501'; end if;
end $$;
create function dashboard_api.create_note(p_matter_id uuid, p_body text, p_visibility text default 'internal')
returns uuid language plpgsql security invoker set search_path = '' as $$ declare v_id uuid; begin insert into legal_ops.notes (organization_id, client_id, matter_id, body, visibility, created_by_actor_id) select organization_id, client_id, id, p_body, p_visibility, legal_ops.current_actor_id() from legal_ops.matters where id = p_matter_id returning id into v_id; return v_id; end $$;
create function dashboard_api.map_dashboard_session(p_client_session_id text, p_matter_id uuid default null, p_organization_id uuid default null)
returns uuid language plpgsql security invoker set search_path = '' as $$ declare v_id uuid; v_org uuid; begin if nullif(trim(p_client_session_id), '') is null then raise exception 'client session id is required' using errcode = '22023'; end if; if p_matter_id is not null then select organization_id into v_org from legal_ops.matters where id = p_matter_id; if v_org is null or not legal_ops.can_access_matter(p_matter_id) then raise exception 'not authorized for matter' using errcode = '42501'; end if; if p_organization_id is not null and p_organization_id <> v_org then raise exception 'organization does not match matter' using errcode = '22023'; end if; else if p_organization_id is null or not legal_ops.is_org_member(p_organization_id) then raise exception 'active organization context is required' using errcode = '42501'; end if; v_org := p_organization_id; end if; insert into legal_ops.dashboard_sessions (organization_id, actor_id, matter_id, client_session_id) values (v_org, legal_ops.current_actor_id(), p_matter_id, p_client_session_id) on conflict (actor_id, client_session_id) do update set matter_id = excluded.matter_id, organization_id = excluded.organization_id, last_seen_at = now() returning id into v_id; return v_id; end $$;
create function dashboard_api.authorize_chat_context(p_matter_id uuid default null, p_organization_id uuid default null)
returns jsonb language plpgsql security invoker set search_path = '' as $$
declare v_org uuid; v_org_name text; v_reference text; v_title text; v_status text; v_client_name text;
begin
  if p_matter_id is not null then
    select m.organization_id, m.reference_number, m.title, m.status, c.display_name
      into v_org, v_reference, v_title, v_status, v_client_name
    from legal_ops.matters m join legal_ops.clients c on c.id = m.client_id
    where m.id = p_matter_id;
    if v_org is null or not legal_ops.can_access_matter(p_matter_id) then raise exception 'not authorized for matter' using errcode = '42501'; end if;
  else
    if p_organization_id is null or not legal_ops.is_org_member(p_organization_id) then raise exception 'active organization context is required' using errcode = '42501'; end if;
    v_org := p_organization_id;
  end if;
  if p_matter_id is not null and p_organization_id is not null and p_organization_id <> v_org then raise exception 'organization does not match matter' using errcode = '22023'; end if;
  select name into v_org_name from legal_ops.organizations where id = v_org;
  return jsonb_build_object('organization_id', v_org, 'organization_name', v_org_name, 'matter_id', p_matter_id, 'actor_id', legal_ops.current_actor_id(), 'matter', case when p_matter_id is null then null else jsonb_build_object('reference_number', v_reference, 'title', v_title, 'status', v_status, 'client_name', v_client_name) end);
end $$;
create function dashboard_api.record_server_agent_action(p_actor_auth_user_id uuid, p_dashboard_session_id uuid, p_action_type text, p_status text, p_matter_id uuid default null, p_result_metadata jsonb default '{}'::jsonb, p_idempotency_key text default null, p_origin text default 'user_requested')
returns uuid language sql security invoker set search_path = '' as $$ select legal_ops.record_server_agent_action(p_actor_auth_user_id => p_actor_auth_user_id, p_dashboard_session_id => p_dashboard_session_id, p_action_type => p_action_type, p_status => p_status, p_matter_id => p_matter_id, p_result_metadata => coalesce(p_result_metadata, '{}'::jsonb), p_idempotency_key => p_idempotency_key, p_origin => p_origin) $$;
create function dashboard_api.can_access_document(p_document_id uuid)
returns boolean language sql stable security invoker set search_path = '' as $$ select exists (select 1 from legal_ops.documents d where d.id = p_document_id) $$;
create function dashboard_api.get_document_download_manifest(p_document_id uuid)
returns jsonb language plpgsql security invoker set search_path = '' as $$
declare v_manifest jsonb;
begin
  if not dashboard_api.can_access_document(p_document_id) then raise exception 'document not found or not authorized' using errcode = '42501'; end if;
  select jsonb_build_object('id', d.id, 'storage_path', d.storage_path, 'bucket', d.storage_bucket) into v_manifest from legal_ops.documents d where d.id = p_document_id and d.deleted_at is null and d.status = 'uploaded';
  if v_manifest is null then raise exception 'document not found or not authorized' using errcode = '42501'; end if;
  return v_manifest;
end $$;
create function dashboard_api.prepare_invitation(p_organization_id uuid, p_email text, p_role_slug text, p_invitation_token text, p_expires_at timestamptz)
returns jsonb language plpgsql security invoker set search_path = '' as $$
declare v_id uuid; v_role_id uuid; v_email text;
begin
  perform legal_ops.assert_org_permission(p_organization_id, 'members.manage');
  v_email := lower(trim(coalesce(p_email, '')));
  if v_email !~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$' or length(coalesce(p_invitation_token, '')) < 24 or p_expires_at <= now() then raise exception 'invalid invitation input' using errcode = '22023'; end if;
  select id into v_role_id from legal_ops.roles where slug = p_role_slug and not is_client_role;
  if v_role_id is null then raise exception 'invalid invitation role' using errcode = '22023'; end if;
  perform pg_catalog.pg_advisory_xact_lock(hashtextextended(p_organization_id::text || ':' || v_email, 0));
  update legal_ops.invitations set status = 'expired' where organization_id = p_organization_id and lower(email) = v_email and status = 'pending' and expires_at <= clock_timestamp();
  select id into v_id from legal_ops.invitations where organization_id = p_organization_id and lower(email) = v_email and status = 'pending' and expires_at > clock_timestamp();
  if v_id is not null then return jsonb_build_object('invitation_id', v_id, 'should_send', false); end if;
  insert into legal_ops.invitations (organization_id, email, role_id, invitation_token_hash, expires_at, invited_by_actor_id, created_at)
  values (p_organization_id, v_email, v_role_id, encode(extensions.digest(p_invitation_token, 'sha256'), 'hex'), p_expires_at, legal_ops.current_actor_id(), clock_timestamp())
  returning id into v_id;
  return jsonb_build_object('invitation_id', v_id, 'should_send', true);
end $$;
create function dashboard_api.mark_invitation_delivery_failed(p_invitation_id uuid)
returns void language plpgsql security invoker set search_path = '' as $$
declare v_org uuid;
begin
  select organization_id into v_org from legal_ops.invitations where id = p_invitation_id;
  perform legal_ops.assert_org_permission(v_org, 'members.manage');
  update legal_ops.invitations set status = 'revoked' where id = p_invitation_id and status = 'pending' and invited_by_actor_id = legal_ops.current_actor_id();
  if not found then raise exception 'pending invitation not found or not authorized' using errcode = '42501'; end if;
end $$;
create function dashboard_api.accept_invitation(p_invitation_token text)
returns jsonb language sql security invoker set search_path = '' as $$ select legal_ops.accept_invitation_for_current_user(p_invitation_token) $$;
create function dashboard_api.update_membership(p_membership_id uuid, p_role_slug text, p_status text)
returns void language plpgsql security invoker set search_path = '' as $$
declare v_org uuid; v_target uuid; v_role uuid; v_is_owner boolean; v_current uuid; v_email text;
begin
  select organization_id, actor_id, role_id into v_org, v_target, v_role from legal_ops.organization_memberships where id = p_membership_id;
  perform legal_ops.assert_org_permission(v_org, 'members.manage');
  perform pg_catalog.pg_advisory_xact_lock(hashtextextended(v_org::text, 0));
  if p_status not in ('active','suspended','revoked') then raise exception 'invalid membership status' using errcode = '22023'; end if;
  select id into v_role from legal_ops.roles where slug = p_role_slug and not is_client_role;
  if v_role is null then raise exception 'invalid membership role' using errcode = '22023'; end if;
  select r.slug = 'owner-managing-lawyer' into v_is_owner from legal_ops.organization_memberships m join legal_ops.roles r on r.id = m.role_id where m.id = p_membership_id;
  v_current := legal_ops.current_actor_id();
  if v_is_owner and (p_status <> 'active' or v_role <> (select id from legal_ops.roles where slug = 'owner-managing-lawyer')) and (select count(*) from legal_ops.organization_memberships m join legal_ops.roles r on r.id = m.role_id where m.organization_id = v_org and m.status = 'active' and r.slug = 'owner-managing-lawyer') <= 1 then raise exception 'cannot remove or demote the last active owner' using errcode = '42501'; end if;
  if v_target = v_current and p_status <> 'active' then raise exception 'cannot suspend or revoke your own membership' using errcode = '42501'; end if;
  select lower(email) into v_email from legal_ops.actors where id = v_target;
  if p_status in ('suspended', 'revoked') then
    update legal_ops.invitations set status = 'revoked' where organization_id = v_org and email = v_email and status = 'pending';
  end if;
  update legal_ops.organization_memberships set role_id = v_role, status = p_status, revoked_at = case when p_status in ('suspended', 'revoked') then clock_timestamp() else null end, updated_at = now() where id = p_membership_id;
end $$;
create function dashboard_api.set_client_access(p_client_id uuid, p_actor_id uuid, p_access_level text, p_expires_at timestamptz default null)
returns void language plpgsql security invoker set search_path = '' as $$ declare v_org uuid; begin select organization_id into v_org from legal_ops.clients where id = p_client_id; perform legal_ops.assert_org_permission(v_org, 'access.manage'); if p_access_level not in ('read','write','manage') or not exists (select 1 from legal_ops.organization_memberships where organization_id = v_org and actor_id = p_actor_id and status = 'active') then raise exception 'invalid client access target' using errcode = '22023'; end if; insert into legal_ops.client_access (organization_id, client_id, actor_id, access_level, expires_at, granted_by_actor_id) values (v_org,p_client_id,p_actor_id,p_access_level,p_expires_at,legal_ops.current_actor_id()) on conflict (client_id,actor_id) do update set access_level=excluded.access_level, expires_at=excluded.expires_at, granted_by_actor_id=excluded.granted_by_actor_id; end $$;
create function dashboard_api.revoke_client_access(p_client_id uuid, p_actor_id uuid)
returns void language plpgsql security invoker set search_path = '' as $$ declare v_org uuid; begin select organization_id into v_org from legal_ops.clients where id=p_client_id; perform legal_ops.assert_org_permission(v_org,'access.manage'); delete from legal_ops.client_access where client_id=p_client_id and actor_id=p_actor_id; end $$;
create function dashboard_api.set_matter_access(p_matter_id uuid, p_actor_id uuid, p_access_level text, p_expires_at timestamptz default null)
returns void language plpgsql security invoker set search_path = '' as $$ declare v_org uuid; begin select organization_id into v_org from legal_ops.matters where id=p_matter_id; perform legal_ops.assert_org_permission(v_org,'access.manage'); if p_access_level not in ('read','write','manage') or not exists (select 1 from legal_ops.organization_memberships where organization_id=v_org and actor_id=p_actor_id and status='active') then raise exception 'invalid matter access target' using errcode='22023'; end if; insert into legal_ops.matter_access (organization_id,matter_id,actor_id,access_level,expires_at,granted_by_actor_id) values(v_org,p_matter_id,p_actor_id,p_access_level,p_expires_at,legal_ops.current_actor_id()) on conflict(matter_id,actor_id) do update set access_level=excluded.access_level,expires_at=excluded.expires_at,granted_by_actor_id=excluded.granted_by_actor_id; end $$;
create function dashboard_api.revoke_matter_access(p_matter_id uuid, p_actor_id uuid)
returns void language plpgsql security invoker set search_path = '' as $$ declare v_org uuid; begin select organization_id into v_org from legal_ops.matters where id=p_matter_id; perform legal_ops.assert_org_permission(v_org,'access.manage'); delete from legal_ops.matter_access where matter_id=p_matter_id and actor_id=p_actor_id; end $$;

-- Invoker functions require underlying SQL privileges. Grant the exact subset
-- they use; the private schema itself remains absent from the Data API.
revoke all on all tables in schema legal_ops from public, anon, authenticated;
grant select on legal_ops.organizations, legal_ops.actors, legal_ops.roles, legal_ops.clients, legal_ops.client_access, legal_ops.contacts, legal_ops.matter_types, legal_ops.matters, legal_ops.matter_access, legal_ops.matter_parties, legal_ops.consultations, legal_ops.tasks, legal_ops.deadlines, legal_ops.notes, legal_ops.documents, legal_ops.document_versions, legal_ops.document_requirements, legal_ops.dashboard_sessions, legal_ops.agent_actions, legal_ops.tool_runs, legal_ops.audit_events, legal_ops.organization_memberships, legal_ops.invitations to authenticated;
grant insert on legal_ops.clients, legal_ops.client_access, legal_ops.contacts, legal_ops.matters, legal_ops.matter_access, legal_ops.tasks, legal_ops.deadlines, legal_ops.documents, legal_ops.document_versions, legal_ops.notes, legal_ops.dashboard_sessions, legal_ops.agent_actions, legal_ops.invitations to authenticated;
grant update on legal_ops.organization_memberships, legal_ops.client_access, legal_ops.matter_access, legal_ops.tasks, legal_ops.documents, legal_ops.document_requirements, legal_ops.dashboard_sessions, legal_ops.agent_actions, legal_ops.invitations to authenticated;
grant delete on legal_ops.client_access, legal_ops.matter_access to authenticated;
revoke all on all functions in schema dashboard_api from public, anon;
grant execute on all functions in schema dashboard_api to authenticated;
revoke all on function dashboard_api.get_document_download_manifest(uuid) from public, anon;
grant execute on function dashboard_api.get_document_download_manifest(uuid) to authenticated;
revoke insert, update, delete on legal_ops.agent_actions from authenticated;
revoke execute on function dashboard_api.record_server_agent_action(uuid, uuid, text, text, uuid, jsonb, text, text) from authenticated, anon, public;
grant usage on schema dashboard_api to service_role;
grant usage on schema legal_ops to service_role;
grant execute on function dashboard_api.record_server_agent_action(uuid, uuid, text, text, uuid, jsonb, text, text) to service_role;
