-- Give the shell and Caroline one RLS-authorized source for the current
-- person's identity, workspace branding, and selected matter/document.
create or replace function dashboard_api.get_user_organizations()
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', organization.id,
    'name', organization.name,
    'slug', organization.slug,
    'role_slug', role.slug,
    'role_name', role.name,
    'actor_id', actor.id,
    'actor_display_name', nullif(trim(actor.display_name), ''),
    'actor_email', actor.email,
    'can_manage_members', legal_ops.has_permission(organization.id, 'members.manage')
  ) order by organization.name, organization.id), '[]'::jsonb)
  from legal_ops.organization_memberships membership
  join legal_ops.organizations organization on organization.id = membership.organization_id
  join legal_ops.roles role on role.id = membership.role_id
  join legal_ops.actors actor on actor.id = membership.actor_id
  where membership.actor_id = legal_ops.current_actor_id()
    and membership.status = 'active'
    and organization.deleted_at is null
$$;

create or replace function dashboard_api.get_user_matters()
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', matter.id,
    'organization_id', matter.organization_id,
    'reference_number', matter.reference_number,
    'title', matter.title,
    'status', matter.status,
    'client_id', matter.client_id,
    'client_name', client.display_name,
    'matter_type_id', matter_type.id,
    'matter_type_name', matter_type.name,
    'assigned_staff', case when legal_ops.is_staff_for_matter(matter.id) then staff.assigned_staff else '[]'::jsonb end
  ) order by matter.updated_at desc), '[]'::jsonb)
  from legal_ops.matters matter
  join legal_ops.clients client on client.id = matter.client_id
  left join legal_ops.matter_types matter_type on matter_type.id = matter.matter_type_id
  left join lateral (
    select coalesce(jsonb_agg(jsonb_build_object(
      'actor_id', matter_access.actor_id,
      'name', coalesce(actor.display_name, 'Staff member'),
      'access_level', matter_access.access_level
    ) order by coalesce(actor.display_name, 'Staff member'), matter_access.actor_id), '[]'::jsonb) assigned_staff
    from legal_ops.matter_access matter_access
    join legal_ops.actors actor on actor.id = matter_access.actor_id
    join legal_ops.organization_memberships membership
      on membership.organization_id = matter_access.organization_id
      and membership.actor_id = matter_access.actor_id
      and membership.status = 'active'
    join legal_ops.roles role on role.id = membership.role_id and not role.is_client_role
    where matter_access.matter_id = matter.id
      and (matter_access.expires_at is null or matter_access.expires_at > now())
  ) staff on true
$$;

create or replace function dashboard_api.get_users_and_access()
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'membership_id', membership.id,
    'organization_id', membership.organization_id,
    'organization_name', organization.name,
    'actor_id', actor.id,
    'display_name', coalesce(nullif(trim(actor.display_name), ''), actor.email),
    'email', actor.email,
    'membership_status', membership.status,
    'role', role.name,
    'role_slug', role.slug,
    'is_current_user', actor.id = legal_ops.current_actor_id(),
    'client_grants', coalesce(client_access.grants, '[]'::jsonb),
    'matter_grants', coalesce(matter_access.grants, '[]'::jsonb)
  ) order by organization.name, coalesce(actor.display_name, actor.email)), '[]'::jsonb)
  from legal_ops.organization_memberships membership
  join legal_ops.organizations organization on organization.id = membership.organization_id
  join legal_ops.actors actor on actor.id = membership.actor_id
  join legal_ops.roles role on role.id = membership.role_id
  left join lateral (
    select jsonb_agg(jsonb_build_object(
      'client_id', access.client_id,
      'access_level', access.access_level,
      'expires_at', access.expires_at
    )) grants
    from legal_ops.client_access access
    where access.actor_id = membership.actor_id
      and access.organization_id = membership.organization_id
  ) client_access on true
  left join lateral (
    select jsonb_agg(jsonb_build_object(
      'matter_id', access.matter_id,
      'access_level', access.access_level,
      'expires_at', access.expires_at
    )) grants
    from legal_ops.matter_access access
    where access.actor_id = membership.actor_id
      and access.organization_id = membership.organization_id
  ) matter_access on true
  where legal_ops.has_permission(membership.organization_id, 'members.manage')
$$;

create function dashboard_api.update_current_actor_profile(p_display_name text)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
declare v_display_name text;
begin
  v_display_name := trim(coalesce(p_display_name, ''));
  if length(v_display_name) < 2 or length(v_display_name) > 120 then
    raise exception 'display name must be between 2 and 120 characters' using errcode = '22023';
  end if;

  update legal_ops.actors
  set display_name = v_display_name,
      updated_at = now()
  where id = legal_ops.current_actor_id()
    and status = 'active'
    and deleted_at is null;

  if not found then
    raise exception 'active actor not found' using errcode = '42501';
  end if;
end
$$;

drop function dashboard_api.authorize_chat_context(uuid, uuid);

create function dashboard_api.authorize_chat_context(
  p_matter_id uuid default null,
  p_organization_id uuid default null,
  p_document_id uuid default null
)
returns jsonb
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_actor_id uuid;
  v_actor_name text;
  v_actor_email text;
  v_organization_id uuid;
  v_organization_name text;
  v_matter_id uuid;
  v_reference_number text;
  v_matter_title text;
  v_matter_status text;
  v_client_name text;
  v_document_matter_id uuid;
  v_document_title text;
  v_document_type text;
  v_document_filename text;
  v_document_status text;
begin
  v_actor_id := legal_ops.current_actor_id();
  select coalesce(nullif(trim(actor.display_name), ''), actor.email), actor.email
    into v_actor_name, v_actor_email
  from legal_ops.actors actor
  where actor.id = v_actor_id and actor.status = 'active' and actor.deleted_at is null;

  if v_actor_id is null or v_actor_email is null then
    raise exception 'active actor context is required' using errcode = '42501';
  end if;

  if p_document_id is not null then
    select document.matter_id, document.title, document.document_type,
           document.original_filename, document.status
      into v_document_matter_id, v_document_title, v_document_type,
           v_document_filename, v_document_status
    from legal_ops.documents document
    where document.id = p_document_id and document.deleted_at is null;

    if v_document_matter_id is null or not legal_ops.can_access_matter(v_document_matter_id) then
      raise exception 'not authorized for document context' using errcode = '42501';
    end if;
    if p_matter_id is not null and p_matter_id <> v_document_matter_id then
      raise exception 'document does not match matter' using errcode = '22023';
    end if;
    v_matter_id := v_document_matter_id;
  else
    v_matter_id := p_matter_id;
  end if;

  if v_matter_id is not null then
    select matter.organization_id, matter.reference_number, matter.title,
           matter.status, client.display_name
      into v_organization_id, v_reference_number, v_matter_title,
           v_matter_status, v_client_name
    from legal_ops.matters matter
    join legal_ops.clients client on client.id = matter.client_id
    where matter.id = v_matter_id;

    if v_organization_id is null or not legal_ops.can_access_matter(v_matter_id) then
      raise exception 'not authorized for matter' using errcode = '42501';
    end if;
  else
    if p_organization_id is null or not legal_ops.is_org_member(p_organization_id) then
      raise exception 'active organization context is required' using errcode = '42501';
    end if;
    v_organization_id := p_organization_id;
  end if;

  if p_organization_id is not null and p_organization_id <> v_organization_id then
    raise exception 'organization does not match selected context' using errcode = '22023';
  end if;

  select organization.name into v_organization_name
  from legal_ops.organizations organization
  where organization.id = v_organization_id;

  return jsonb_build_object(
    'organization_id', v_organization_id,
    'organization_name', v_organization_name,
    'actor', jsonb_build_object(
      'id', v_actor_id,
      'display_name', v_actor_name,
      'email', v_actor_email
    ),
    'matter_id', v_matter_id,
    'matter', case when v_matter_id is null then null else jsonb_build_object(
      'reference_number', v_reference_number,
      'title', v_matter_title,
      'status', v_matter_status,
      'client_name', v_client_name
    ) end,
    'document_id', p_document_id,
    'document', case when p_document_id is null then null else jsonb_build_object(
      'title', v_document_title,
      'document_type', v_document_type,
      'filename', v_document_filename,
      'status', v_document_status
    ) end
  );
end
$$;

revoke all on function dashboard_api.update_current_actor_profile(text) from public, anon;
revoke all on function dashboard_api.authorize_chat_context(uuid, uuid, uuid) from public, anon;
grant execute on function dashboard_api.update_current_actor_profile(text) to authenticated;
grant execute on function dashboard_api.authorize_chat_context(uuid, uuid, uuid) to authenticated;
