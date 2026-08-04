create function legal_ops.role_has_permission(p_role_id uuid, p_permission_slug text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from legal_ops.role_permissions rp
    join legal_ops.permissions p on p.id = rp.permission_id
    where rp.role_id = p_role_id
      and p.slug = p_permission_slug
  )
$$;

revoke all on function legal_ops.role_has_permission(uuid, text) from public, anon;
grant execute on function legal_ops.role_has_permission(uuid, text) to authenticated;

create or replace function dashboard_api.update_membership(p_membership_id uuid, p_role_slug text, p_status text)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_org uuid;
  v_target uuid;
  v_role uuid;
  v_current uuid;
  v_email text;
  v_existing_is_manager boolean;
  v_target_is_manager boolean;
begin
  select organization_id, actor_id
  into v_org, v_target
  from legal_ops.organization_memberships
  where id = p_membership_id;

  perform legal_ops.assert_org_permission(v_org, 'members.manage');
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(v_org::text, 0));

  if p_status not in ('active', 'suspended', 'revoked') then
    raise exception 'invalid membership status' using errcode = '22023';
  end if;

  select r.id, legal_ops.role_has_permission(r.id, 'members.manage')
  into v_role, v_target_is_manager
  from legal_ops.roles r
  where r.slug = p_role_slug
    and not r.is_client_role;

  if v_role is null then
    raise exception 'invalid membership role' using errcode = '22023';
  end if;

  select exists (
    select 1
    from legal_ops.organization_memberships m
    where m.id = p_membership_id
      and m.status = 'active'
      and legal_ops.role_has_permission(m.role_id, 'members.manage')
  )
  into v_existing_is_manager;

  if v_existing_is_manager
     and (p_status <> 'active' or not v_target_is_manager)
     and (
       select count(*)
       from legal_ops.organization_memberships m
       where m.organization_id = v_org
         and m.status = 'active'
         and legal_ops.role_has_permission(m.role_id, 'members.manage')
     ) <= 1 then
    raise exception 'cannot remove the last active membership manager' using errcode = '42501';
  end if;

  v_current := legal_ops.current_actor_id();
  if v_target = v_current and p_status <> 'active' then
    raise exception 'cannot suspend or revoke your own membership' using errcode = '42501';
  end if;

  select lower(email) into v_email from legal_ops.actors where id = v_target;
  if p_status in ('suspended', 'revoked') then
    update legal_ops.invitations
    set status = 'revoked'
    where organization_id = v_org
      and email = v_email
      and status = 'pending';
  end if;

  update legal_ops.organization_memberships
  set role_id = v_role,
      status = p_status,
      revoked_at = case when p_status in ('suspended', 'revoked') then clock_timestamp() else null end,
      updated_at = now()
  where id = p_membership_id;
end
$$;
