begin;
select plan(5);

insert into auth.users (id, instance_id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
values
  ('d1000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'invite-manager@example.invalid', 'not-used', now(), '{}', '{}', now(), now()),
  ('d2000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'recipient@example.invalid', 'not-used', now(), '{}', '{}', now(), now()),
  ('d3000000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'other@example.invalid', 'not-used', now(), '{}', '{}', now(), now()),
  ('d4000000-0000-0000-0000-000000000004', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'revoked@example.invalid', 'not-used', now(), '{}', '{}', now(), now());

insert into legal_ops.organizations (id, slug, name)
values ('d0000000-0000-0000-0000-000000000000', 'invitation-id-test', 'Invitation ID Test');
insert into legal_ops.actors (id, auth_user_id, email)
values
  ('d1000000-0000-0000-0000-000000000001', 'd1000000-0000-0000-0000-000000000001', 'invite-manager@example.invalid'),
  ('d4000000-0000-0000-0000-000000000004', 'd4000000-0000-0000-0000-000000000004', 'revoked@example.invalid');
insert into legal_ops.organization_memberships (organization_id, actor_id, role_id, status)
select 'd0000000-0000-0000-0000-000000000000', 'd1000000-0000-0000-0000-000000000001', id, 'active'
from legal_ops.roles where slug = 'owner-managing-lawyer';
insert into legal_ops.organization_memberships (organization_id, actor_id, role_id, status, revoked_at)
select 'd0000000-0000-0000-0000-000000000000', 'd4000000-0000-0000-0000-000000000004', id, 'revoked', now()
from legal_ops.roles where slug = 'lawyer';

insert into legal_ops.invitations (id, organization_id, email, role_id, invitation_token_hash, expires_at, invited_by_actor_id, created_at)
select 'd2000000-0000-0000-0000-000000000002', 'd0000000-0000-0000-0000-000000000000', 'recipient@example.invalid', id, 'unused-success-hash', now() + interval '1 day', 'd1000000-0000-0000-0000-000000000001', now()
from legal_ops.roles where slug = 'lawyer';
insert into legal_ops.invitations (id, organization_id, email, role_id, invitation_token_hash, expires_at, invited_by_actor_id, created_at)
select 'd3000000-0000-0000-0000-000000000003', 'd0000000-0000-0000-0000-000000000000', 'mismatch@example.invalid', id, 'unused-mismatch-hash', now() + interval '1 day', 'd1000000-0000-0000-0000-000000000001', now()
from legal_ops.roles where slug = 'lawyer';
insert into legal_ops.invitations (id, organization_id, email, role_id, invitation_token_hash, expires_at, invited_by_actor_id, created_at)
select 'd5000000-0000-0000-0000-000000000005', 'd0000000-0000-0000-0000-000000000000', 'other@example.invalid', id, 'unused-expired-hash', now() - interval '1 minute', 'd1000000-0000-0000-0000-000000000001', now()
from legal_ops.roles where slug = 'lawyer';
insert into legal_ops.invitations (id, organization_id, email, role_id, invitation_token_hash, expires_at, invited_by_actor_id, created_at)
select 'd4000000-0000-0000-0000-000000000004', 'd0000000-0000-0000-0000-000000000000', 'revoked@example.invalid', id, 'unused-revoked-hash', now() + interval '1 day', 'd1000000-0000-0000-0000-000000000001', now() - interval '1 hour'
from legal_ops.roles where slug = 'lawyer';

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"d2000000-0000-0000-0000-000000000002","email":"Recipient@Example.Invalid"}', true);
select is(
  (dashboard_api.accept_invitation_by_id('d2000000-0000-0000-0000-000000000002')->>'organization_id')::uuid,
  'd0000000-0000-0000-0000-000000000000'::uuid,
  'ID acceptance derives authorization from the authenticated JWT email'
);
select throws_ok(
  $$ select dashboard_api.accept_invitation_by_id('d2000000-0000-0000-0000-000000000002') $$,
  '42501', 'invalid, expired, or consumed invitation', 'accepted invitation IDs cannot be replayed'
);
select throws_ok(
  $$ select dashboard_api.accept_invitation_by_id('d3000000-0000-0000-0000-000000000003') $$,
  '42501', 'invalid, expired, or consumed invitation', 'ID acceptance rejects a mismatched JWT email'
);
select set_config('request.jwt.claims', '{"sub":"d3000000-0000-0000-0000-000000000003","email":"other@example.invalid"}', true);
select throws_ok(
  $$ select dashboard_api.accept_invitation_by_id('d5000000-0000-0000-0000-000000000005') $$,
  '42501', 'invalid, expired, or consumed invitation', 'expired invitation IDs are rejected'
);
select set_config('request.jwt.claims', '{"sub":"d4000000-0000-0000-0000-000000000004","email":"revoked@example.invalid"}', true);
select throws_ok(
  $$ select dashboard_api.accept_invitation_by_id('d4000000-0000-0000-0000-000000000004') $$,
  '42501', 'invalid, expired, or consumed invitation', 'revoked memberships cannot accept stale invitation IDs'
);

select * from finish();
rollback;
