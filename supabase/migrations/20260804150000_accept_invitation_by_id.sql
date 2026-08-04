-- Callback URLs carry an invitation record ID, never the raw capability token.
-- Authorization still comes exclusively from the authenticated JWT email and the
-- locked pending invitation row.
create function legal_ops.accept_invitation_for_current_user_by_id(p_invitation_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_invitation legal_ops.invitations%rowtype;
  v_auth_user_id uuid;
  v_email text;
  v_actor_id uuid;
  v_membership legal_ops.organization_memberships%rowtype;
begin
  v_auth_user_id := (select auth.uid());
  v_email := lower(nullif((select auth.jwt() ->> 'email'), ''));
  if v_auth_user_id is null or v_email is null or p_invitation_id is null then
    raise exception 'invalid, expired, or consumed invitation' using errcode = '42501';
  end if;

  select * into v_invitation
  from legal_ops.invitations
  where id = p_invitation_id
    and status = 'pending'
    and expires_at > now()
    and lower(email) = v_email
  for update;
  if not found then
    raise exception 'invalid, expired, or consumed invitation' using errcode = '42501';
  end if;
  if not exists (select 1 from auth.users where id = v_auth_user_id) then
    raise exception 'authenticated user no longer exists' using errcode = '42501';
  end if;

  insert into legal_ops.actors (auth_user_id, email)
  values (v_auth_user_id, v_email)
  on conflict (auth_user_id) do update set email = excluded.email, updated_at = now()
  returning id into v_actor_id;

  select * into v_membership
  from legal_ops.organization_memberships
  where organization_id = v_invitation.organization_id and actor_id = v_actor_id
  for update;
  if found and v_membership.status in ('suspended', 'revoked')
    and v_membership.revoked_at is not null
    and v_invitation.created_at <= v_membership.revoked_at then
    update legal_ops.invitations set status = 'revoked' where id = v_invitation.id;
    raise exception 'invalid, expired, or consumed invitation' using errcode = '42501';
  end if;

  insert into legal_ops.organization_memberships (organization_id, actor_id, role_id, status)
  values (v_invitation.organization_id, v_actor_id, v_invitation.role_id, 'active')
  on conflict (organization_id, actor_id) do update
    set role_id = excluded.role_id, status = 'active', revoked_at = null, updated_at = now();
  update legal_ops.invitations set status = 'accepted', accepted_at = now() where id = v_invitation.id;
  return jsonb_build_object('organization_id', v_invitation.organization_id, 'role_id', v_invitation.role_id, 'actor_id', v_actor_id);
end
$$;

create function dashboard_api.accept_invitation_by_id(p_invitation_id uuid)
returns jsonb language sql security invoker set search_path = '' as $$
  select legal_ops.accept_invitation_for_current_user_by_id(p_invitation_id)
$$;

revoke all on function legal_ops.accept_invitation_for_current_user_by_id(uuid) from public, anon;
grant execute on function legal_ops.accept_invitation_for_current_user_by_id(uuid) to authenticated;
revoke all on function dashboard_api.accept_invitation_by_id(uuid) from public, anon;
grant execute on function dashboard_api.accept_invitation_by_id(uuid) to authenticated;
