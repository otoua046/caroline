-- Access managers need a record picker even when ordinary client/matter RLS
-- intentionally withholds the record itself. This private helper returns only
-- the labels required to manage grants and starts from the authenticated actor.
create function legal_ops.get_access_management_catalog()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare v_actor_id uuid;
begin
  v_actor_id := legal_ops.current_actor_id();
  if v_actor_id is null or not exists (
    select 1
    from legal_ops.organization_memberships membership
    where membership.actor_id = v_actor_id
      and membership.status = 'active'
      and legal_ops.has_permission(membership.organization_id, 'access.manage')
  ) then
    raise exception 'not authorized' using errcode = '42501';
  end if;

  return jsonb_build_object(
    'clients', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'id', client.id,
        'name', client.display_name,
        'organization_id', client.organization_id
      ) order by client.display_name, client.id), '[]'::jsonb)
      from legal_ops.clients client
      where client.deleted_at is null
        and legal_ops.has_permission(client.organization_id, 'access.manage')
    ),
    'matters', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'id', matter.id,
        'title', matter.title,
        'reference_number', matter.reference_number,
        'client_id', client.id,
        'client_name', client.display_name,
        'organization_id', matter.organization_id
      ) order by client.display_name, matter.reference_number, matter.id), '[]'::jsonb)
      from legal_ops.matters matter
      join legal_ops.clients client on client.id = matter.client_id
      where matter.deleted_at is null
        and client.deleted_at is null
        and legal_ops.has_permission(matter.organization_id, 'access.manage')
    )
  );
end
$$;

-- Mutation RPCs remain SECURITY INVOKER. This helper resolves an unreadable
-- record's organization only after proving the caller has access.manage, so it
-- leaks neither record existence nor ordinary record data to other callers.
create function legal_ops.access_managed_record_organization(
  p_record_type text,
  p_record_id uuid
)
returns uuid
language plpgsql
stable
security definer
set search_path = ''
as $$
declare v_organization_id uuid;
begin
  case p_record_type
    when 'client' then
      select client.organization_id into v_organization_id
      from legal_ops.clients client
      where client.id = p_record_id
        and client.deleted_at is null;
    when 'matter' then
      select matter.organization_id into v_organization_id
      from legal_ops.matters matter
      join legal_ops.clients client on client.id = matter.client_id
      where matter.id = p_record_id
        and matter.deleted_at is null
        and client.deleted_at is null;
    else
      raise exception 'not authorized' using errcode = '42501';
  end case;

  if v_organization_id is null
    or not legal_ops.has_permission(v_organization_id, 'access.manage') then
    raise exception 'not authorized' using errcode = '42501';
  end if;

  return v_organization_id;
end
$$;

revoke all on function legal_ops.get_access_management_catalog() from public, anon;
revoke all on function legal_ops.access_managed_record_organization(text, uuid) from public, anon;
grant execute on function legal_ops.get_access_management_catalog() to authenticated;
grant execute on function legal_ops.access_managed_record_organization(text, uuid) to authenticated;

-- Grant enumeration is access-management metadata, not client/matter content.
drop policy matter_access_read on legal_ops.matter_access;
create policy matter_access_read on legal_ops.matter_access
for select to authenticated
using (
  actor_id = legal_ops.current_actor_id()
  or legal_ops.is_staff_for_matter(matter_id)
  or legal_ops.has_permission(organization_id, 'access.manage')
);

create function dashboard_api.get_access_management_catalog()
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  select legal_ops.get_access_management_catalog()
$$;

revoke all on function dashboard_api.get_access_management_catalog() from public, anon;
grant execute on function dashboard_api.get_access_management_catalog() to authenticated;

create or replace function dashboard_api.set_client_access(
  p_client_id uuid,
  p_actor_id uuid,
  p_access_level text,
  p_expires_at timestamptz default null
)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
declare v_organization_id uuid;
begin
  v_organization_id := legal_ops.access_managed_record_organization('client', p_client_id);
  if p_access_level not in ('read', 'write', 'manage') or not exists (
    select 1
    from legal_ops.organization_memberships membership
    where membership.organization_id = v_organization_id
      and membership.actor_id = p_actor_id
      and membership.status = 'active'
  ) then
    raise exception 'invalid client access target' using errcode = '22023';
  end if;

  insert into legal_ops.client_access (
    organization_id, client_id, actor_id, access_level, expires_at, granted_by_actor_id
  ) values (
    v_organization_id, p_client_id, p_actor_id, p_access_level, p_expires_at, legal_ops.current_actor_id()
  )
  on conflict (client_id, actor_id) do update
    set access_level = excluded.access_level,
        expires_at = excluded.expires_at,
        granted_by_actor_id = excluded.granted_by_actor_id;
end
$$;

create or replace function dashboard_api.revoke_client_access(
  p_client_id uuid,
  p_actor_id uuid
)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
begin
  perform legal_ops.access_managed_record_organization('client', p_client_id);
  delete from legal_ops.client_access
  where client_id = p_client_id
    and actor_id = p_actor_id;
end
$$;

create or replace function dashboard_api.set_matter_access(
  p_matter_id uuid,
  p_actor_id uuid,
  p_access_level text,
  p_expires_at timestamptz default null
)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
declare v_organization_id uuid;
begin
  v_organization_id := legal_ops.access_managed_record_organization('matter', p_matter_id);
  if p_access_level not in ('read', 'write', 'manage') or not exists (
    select 1
    from legal_ops.organization_memberships membership
    where membership.organization_id = v_organization_id
      and membership.actor_id = p_actor_id
      and membership.status = 'active'
  ) then
    raise exception 'invalid matter access target' using errcode = '22023';
  end if;

  insert into legal_ops.matter_access (
    organization_id, matter_id, actor_id, access_level, expires_at, granted_by_actor_id
  ) values (
    v_organization_id, p_matter_id, p_actor_id, p_access_level, p_expires_at, legal_ops.current_actor_id()
  )
  on conflict (matter_id, actor_id) do update
    set access_level = excluded.access_level,
        expires_at = excluded.expires_at,
        granted_by_actor_id = excluded.granted_by_actor_id;
end
$$;

create or replace function dashboard_api.revoke_matter_access(
  p_matter_id uuid,
  p_actor_id uuid
)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
begin
  perform legal_ops.access_managed_record_organization('matter', p_matter_id);
  delete from legal_ops.matter_access
  where matter_id = p_matter_id
    and actor_id = p_actor_id;
end
$$;
