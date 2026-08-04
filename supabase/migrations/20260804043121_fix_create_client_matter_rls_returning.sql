-- These functions run as SECURITY INVOKER. An INSERT ... RETURNING is subject
-- to the table SELECT policy, so return a pre-generated UUID only after the
-- row's owner access grant has been inserted.
create or replace function dashboard_api.create_client(
  p_organization_id uuid,
  p_display_name text,
  p_primary_email text default null
)
returns uuid language plpgsql security invoker set search_path = '' as $$
declare v_id uuid := gen_random_uuid(); v_actor uuid := legal_ops.current_actor_id();
begin
  perform legal_ops.assert_org_permission(p_organization_id, 'clients.create');
  insert into legal_ops.clients (id, organization_id, display_name, created_by_actor_id)
  values (v_id, p_organization_id, p_display_name, v_actor);
  insert into legal_ops.client_access (organization_id, client_id, actor_id, access_level, granted_by_actor_id)
  values (p_organization_id, v_id, v_actor, 'manage', v_actor);
  if p_primary_email is not null then
    insert into legal_ops.contacts (organization_id, client_id, full_name, email, created_by_actor_id)
    values (p_organization_id, v_id, p_display_name, p_primary_email, v_actor);
  end if;
  return v_id;
end
$$;

create or replace function dashboard_api.create_matter(
  p_client_id uuid,
  p_reference_number text,
  p_title text,
  p_matter_type_id uuid default null
)
returns uuid language plpgsql security invoker set search_path = '' as $$
declare v_id uuid := gen_random_uuid(); v_org uuid; v_actor uuid := legal_ops.current_actor_id();
begin
  if nullif(trim(p_reference_number), '') is null then raise exception 'reference number is required' using errcode = '22023'; end if;
  if nullif(trim(p_title), '') is null then raise exception 'matter title is required' using errcode = '22023'; end if;
  select organization_id into v_org from legal_ops.clients where id = p_client_id;
  perform legal_ops.assert_org_permission(v_org, 'matters.create');
  if not legal_ops.can_access_client(p_client_id) then raise exception 'not authorized for client' using errcode = '42501'; end if;
  if p_matter_type_id is not null and not exists (select 1 from legal_ops.matter_types mt where mt.id = p_matter_type_id and mt.organization_id = v_org and mt.active) then raise exception 'invalid matter type for organization' using errcode = '22023'; end if;
  insert into legal_ops.matters (id, organization_id, client_id, matter_type_id, reference_number, title, created_by_actor_id)
  values (v_id, v_org, p_client_id, p_matter_type_id, trim(p_reference_number), trim(p_title), v_actor);
  insert into legal_ops.matter_access (organization_id, matter_id, actor_id, access_level, granted_by_actor_id)
  values (v_org, v_id, v_actor, 'manage', v_actor);
  return v_id;
end
$$;
