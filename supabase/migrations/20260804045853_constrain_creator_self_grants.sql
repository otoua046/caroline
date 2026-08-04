-- A creator may receive the single bootstrap grant needed to work with the
-- record it just inserted, but that exception is not general access management.
-- The immutable audit trigger is the transaction-scoped proof: authenticated
-- callers cannot write audit events, so changing business-row timestamps cannot
-- make a historical record eligible again.
create function legal_ops.is_current_transaction_entity_creation(
  p_organization_id uuid,
  p_entity_id uuid,
  p_entity_type text,
  p_actor_id uuid
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select
    p_actor_id = legal_ops.current_actor_id()
    and p_entity_type in ('clients', 'matters')
    and exists (
      select 1
      from legal_ops.audit_events audit_event
      where audit_event.organization_id = p_organization_id
        and audit_event.actor_id = p_actor_id
        and audit_event.entity_id = p_entity_id
        and audit_event.entity_type = p_entity_type
        and audit_event.event_type = p_entity_type || '.insert'
        and audit_event.occurred_at >= transaction_timestamp()
    )
    and (
      (p_entity_type = 'clients' and exists (
        select 1
        from legal_ops.clients client
        where client.id = p_entity_id
          and client.organization_id = p_organization_id
          and client.created_by_actor_id = p_actor_id
          and client.created_at >= transaction_timestamp()
      ))
      or
      (p_entity_type = 'matters' and exists (
        select 1
        from legal_ops.matters matter
        where matter.id = p_entity_id
          and matter.organization_id = p_organization_id
          and matter.created_by_actor_id = p_actor_id
          and matter.created_at >= transaction_timestamp()
      ))
    )
$$;

-- `create_client` may optionally make its one matching primary contact even
-- for a clients.create-only role. Later contacts still require clients.write.
create function legal_ops.is_initial_contact_for_current_transaction_client(
  p_organization_id uuid,
  p_client_id uuid,
  p_actor_id uuid,
  p_full_name text,
  p_relationship text,
  p_source text,
  p_external_id text
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select
    legal_ops.is_current_transaction_entity_creation(
      p_organization_id,
      p_client_id,
      'clients',
      p_actor_id
    )
    and p_relationship = 'client'
    and p_source = 'manual'
    and p_external_id is null
    and exists (
      select 1
      from legal_ops.clients client
      where client.id = p_client_id
        and client.organization_id = p_organization_id
        and client.display_name = p_full_name
    )
    and not exists (
      select 1
      from legal_ops.contacts contact
      where contact.client_id = p_client_id
    )
$$;

revoke all on function legal_ops.is_current_transaction_entity_creation(uuid, uuid, text, uuid) from public, anon;
revoke all on function legal_ops.is_initial_contact_for_current_transaction_client(uuid, uuid, uuid, text, text, text, text) from public, anon;
grant execute on function legal_ops.is_current_transaction_entity_creation(uuid, uuid, text, uuid) to authenticated;
grant execute on function legal_ops.is_initial_contact_for_current_transaction_client(uuid, uuid, uuid, text, text, text, text) to authenticated;

-- Keep ordinary access management unchanged. Only a brand-new record's creator
-- may add their own non-expiring manage grant, and only on INSERT.
drop policy client_access_write_insert on legal_ops.client_access;
create policy client_access_write_insert on legal_ops.client_access
for insert to authenticated
with check (
  legal_ops.has_permission(organization_id, 'access.manage')
  or (
    actor_id = legal_ops.current_actor_id()
    and granted_by_actor_id = legal_ops.current_actor_id()
    and access_level = 'manage'
    and expires_at is null
    and legal_ops.is_current_transaction_entity_creation(
      organization_id,
      client_id,
      'clients',
      actor_id
    )
  )
);

drop policy matter_access_write_insert on legal_ops.matter_access;
create policy matter_access_write_insert on legal_ops.matter_access
for insert to authenticated
with check (
  legal_ops.has_permission(organization_id, 'access.manage')
  or (
    actor_id = legal_ops.current_actor_id()
    and granted_by_actor_id = legal_ops.current_actor_id()
    and access_level = 'manage'
    and expires_at is null
    and legal_ops.is_current_transaction_entity_creation(
      organization_id,
      matter_id,
      'matters',
      actor_id
    )
  )
);

-- A matters.create permission is not access management. Keep the ordinary
-- update/delete paths restricted to access managers; creator bootstrap exists
-- only for the INSERT above.
drop policy matter_access_write_update on legal_ops.matter_access;
create policy matter_access_write_update on legal_ops.matter_access
for update to authenticated
using (legal_ops.has_permission(organization_id, 'access.manage'))
with check (legal_ops.has_permission(organization_id, 'access.manage'));

drop policy matter_access_write_delete on legal_ops.matter_access;
create policy matter_access_write_delete on legal_ops.matter_access
for delete to authenticated
using (legal_ops.has_permission(organization_id, 'access.manage'));

drop policy contacts_write_insert on legal_ops.contacts;
create policy contacts_write_insert on legal_ops.contacts
for insert to authenticated
with check (
  (
    legal_ops.can_access_client(client_id)
    and legal_ops.has_permission(organization_id, 'clients.write')
  )
  or (
    created_by_actor_id = legal_ops.current_actor_id()
    and legal_ops.is_initial_contact_for_current_transaction_client(
      organization_id,
      client_id,
      created_by_actor_id,
      full_name,
      relationship,
      source,
      external_id
    )
  )
);
