begin;
select plan(31);

insert into auth.users (id, instance_id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
values
 ('66666666-6666-6666-6666-666666666666','00000000-0000-0000-0000-000000000000','authenticated','authenticated','catalog-owner@example.invalid','not-used',now(),'{}','{}',now(),now()),
 ('77777777-7777-7777-7777-777777777777','00000000-0000-0000-0000-000000000000','authenticated','authenticated','catalog-lawyer@example.invalid','not-used',now(),'{}','{}',now(),now()),
 ('88888888-8888-8888-8888-888888888888','00000000-0000-0000-0000-000000000000','authenticated','authenticated','catalog-admin@example.invalid','not-used',now(),'{}','{}',now(),now());
insert into legal_ops.organizations (id, slug, name) values ('cccccccc-cccc-cccc-cccc-cccccccccccc', 'catalog-org', 'Catalog Organization');
insert into legal_ops.actors (id, auth_user_id, display_name) values
 ('60000000-0000-0000-0000-000000000006','66666666-6666-6666-6666-666666666666','Catalog Owner'),
 ('70000000-0000-0000-0000-000000000007','77777777-7777-7777-7777-777777777777','Catalog Lawyer'),
 ('80000000-0000-0000-0000-000000000008','88888888-8888-8888-8888-888888888888','Catalog Administrator');
insert into legal_ops.organization_memberships (id, organization_id, actor_id, role_id)
select '61000000-0000-0000-0000-000000000006', 'cccccccc-cccc-cccc-cccc-cccccccccccc', '60000000-0000-0000-0000-000000000006', id from legal_ops.roles where slug = 'owner-managing-lawyer';
insert into legal_ops.organization_memberships (id, organization_id, actor_id, role_id)
select '71000000-0000-0000-0000-000000000007', 'cccccccc-cccc-cccc-cccc-cccccccccccc', '70000000-0000-0000-0000-000000000007', id from legal_ops.roles where slug = 'lawyer';
insert into legal_ops.organization_memberships (id, organization_id, actor_id, role_id)
select '81000000-0000-0000-0000-000000000008', 'cccccccc-cccc-cccc-cccc-cccccccccccc', '80000000-0000-0000-0000-000000000008', id from legal_ops.roles where slug = 'administrator';
insert into legal_ops.matter_types (id, organization_id, slug, name) values ('cccccccc-0000-0000-0000-000000000010', 'cccccccc-cccc-cccc-cccc-cccccccccccc', 'catalog-type', 'Catalog type');

set local role authenticated;
set local request.jwt.claim.sub = '77777777-7777-7777-7777-777777777777';
set local request.jwt.claim.email = 'catalog-lawyer@example.invalid';
set local request.jwt.claims = '{"sub":"77777777-7777-7777-7777-777777777777","email":"catalog-lawyer@example.invalid","role":"authenticated"}';
create temporary table catalog_created (client_id uuid not null, matter_id uuid not null);
select lives_ok($$ insert into catalog_created (client_id, matter_id) select client_id, dashboard_api.create_matter(client_id, 'CATALOG-1', 'Lawyer-created catalog matter', 'cccccccc-0000-0000-0000-000000000010') from (select dashboard_api.create_client('cccccccc-cccc-cccc-cccc-cccccccccccc', 'Lawyer-created catalog client', null) as client_id) created $$, 'lawyer can create the catalog fixture records');

set local request.jwt.claim.sub = '66666666-6666-6666-6666-666666666666';
set local request.jwt.claim.email = 'catalog-owner@example.invalid';
set local request.jwt.claims = '{"sub":"66666666-6666-6666-6666-666666666666","email":"catalog-owner@example.invalid","role":"authenticated"}';
select is(jsonb_array_length(dashboard_api.get_user_clients()), 0, 'owner without a record grant still has no ordinary client list visibility');
select is(jsonb_array_length(dashboard_api.get_user_matters()), 0, 'owner without a record grant still has no ordinary matter list visibility');
select is(jsonb_array_length(dashboard_api.get_access_management_catalog()->'clients'), 1, 'owner without a record grant receives the minimal client catalog');
select is(jsonb_array_length(dashboard_api.get_access_management_catalog()->'matters'), 1, 'owner without a record grant receives the minimal matter catalog');
select is(dashboard_api.get_access_management_catalog()->'clients'->0 ? 'status', false, 'client catalog excludes ordinary record fields');
select is(dashboard_api.get_access_management_catalog()->'matters'->0 ? 'status', false, 'matter catalog excludes ordinary record fields');
select is((select count(*)::integer from jsonb_array_elements(dashboard_api.get_users_and_access()) user_row cross join lateral jsonb_array_elements(user_row->'matter_grants') grant_row where user_row->>'actor_id' = '70000000-0000-0000-0000-000000000007' and grant_row->>'matter_id' = (select matter_id::text from catalog_created)), 1, 'access manager can enumerate a lawyer-created matter grant without record visibility');
select lives_ok($$ select dashboard_api.set_client_access((select client_id from catalog_created), '80000000-0000-0000-0000-000000000008', 'read') $$, 'owner can grant access to a lawyer-created client without a record grant');
select lives_ok($$ select dashboard_api.set_matter_access((select matter_id from catalog_created), '80000000-0000-0000-0000-000000000008', 'read') $$, 'owner can grant access to a lawyer-created matter without a record grant');
select lives_ok($$ select dashboard_api.revoke_client_access((select client_id from catalog_created), '80000000-0000-0000-0000-000000000008') $$, 'owner can revoke a lawyer-created client grant without a record grant');
select lives_ok($$ select dashboard_api.revoke_matter_access((select matter_id from catalog_created), '80000000-0000-0000-0000-000000000008') $$, 'owner can revoke a lawyer-created matter grant without a record grant');

set local request.jwt.claim.sub = '88888888-8888-8888-8888-888888888888';
set local request.jwt.claim.email = 'catalog-admin@example.invalid';
set local request.jwt.claims = '{"sub":"88888888-8888-8888-8888-888888888888","email":"catalog-admin@example.invalid","role":"authenticated"}';
select is(jsonb_array_length(dashboard_api.get_user_clients()), 0, 'administrator without a record grant still has no ordinary client list visibility');
select is(jsonb_array_length(dashboard_api.get_user_matters()), 0, 'administrator without a record grant still has no ordinary matter list visibility');
select is(jsonb_array_length(dashboard_api.get_access_management_catalog()->'clients'), 1, 'administrator without a record grant receives the minimal client catalog');
select is(jsonb_array_length(dashboard_api.get_access_management_catalog()->'matters'), 1, 'administrator without a record grant receives the minimal matter catalog');
select lives_ok($$ select dashboard_api.set_client_access((select client_id from catalog_created), '60000000-0000-0000-0000-000000000006', 'read') $$, 'administrator can grant access to a lawyer-created client without a record grant');
select lives_ok($$ select dashboard_api.set_matter_access((select matter_id from catalog_created), '60000000-0000-0000-0000-000000000006', 'read') $$, 'administrator can grant access to a lawyer-created matter without a record grant');
select lives_ok($$ select dashboard_api.revoke_client_access((select client_id from catalog_created), '60000000-0000-0000-0000-000000000006') $$, 'administrator can revoke a lawyer-created client grant without a record grant');
select lives_ok($$ select dashboard_api.revoke_matter_access((select matter_id from catalog_created), '60000000-0000-0000-0000-000000000006') $$, 'administrator can revoke a lawyer-created matter grant without a record grant');

reset role;
insert into legal_ops.clients (id, organization_id, display_name, created_by_actor_id, deleted_at) values
 ('cccccccc-0000-0000-0000-000000000011', 'cccccccc-cccc-cccc-cccc-cccccccccccc', 'Deleted catalog client', '60000000-0000-0000-0000-000000000006', now()),
 ('cccccccc-0000-0000-0000-000000000012', 'cccccccc-cccc-cccc-cccc-cccccccccccc', 'Live catalog client', '60000000-0000-0000-0000-000000000006', null),
 ('cccccccc-0000-0000-0000-000000000014', 'cccccccc-cccc-cccc-cccc-cccccccccccc', 'Deleted catalog matter parent', '60000000-0000-0000-0000-000000000006', now());
insert into legal_ops.matters (id, organization_id, client_id, matter_type_id, reference_number, title, created_by_actor_id, deleted_at) values
 ('cccccccc-0000-0000-0000-000000000013', 'cccccccc-cccc-cccc-cccc-cccccccccccc', 'cccccccc-0000-0000-0000-000000000012', 'cccccccc-0000-0000-0000-000000000010', 'CATALOG-DELETED-MATTER', 'Deleted catalog matter', '60000000-0000-0000-0000-000000000006', now()),
 ('cccccccc-0000-0000-0000-000000000015', 'cccccccc-cccc-cccc-cccc-cccccccccccc', 'cccccccc-0000-0000-0000-000000000014', 'cccccccc-0000-0000-0000-000000000010', 'CATALOG-DELETED-PARENT', 'Matter with deleted catalog parent', '60000000-0000-0000-0000-000000000006', null);

set local role authenticated;
set local request.jwt.claim.sub = '66666666-6666-6666-6666-666666666666';
set local request.jwt.claim.email = 'catalog-owner@example.invalid';
set local request.jwt.claims = '{"sub":"66666666-6666-6666-6666-666666666666","email":"catalog-owner@example.invalid","role":"authenticated"}';
select throws_ok($$ select dashboard_api.set_client_access('cccccccc-0000-0000-0000-000000000011', '70000000-0000-0000-0000-000000000007', 'read') $$, '42501', 'not authorized', 'access manager cannot grant access to a deleted client');
select throws_ok($$ select dashboard_api.revoke_client_access('cccccccc-0000-0000-0000-000000000011', '70000000-0000-0000-0000-000000000007') $$, '42501', 'not authorized', 'access manager cannot revoke access to a deleted client');
select throws_ok($$ select dashboard_api.set_matter_access('cccccccc-0000-0000-0000-000000000013', '70000000-0000-0000-0000-000000000007', 'read') $$, '42501', 'not authorized', 'access manager cannot grant access to a deleted matter');
select throws_ok($$ select dashboard_api.revoke_matter_access('cccccccc-0000-0000-0000-000000000013', '70000000-0000-0000-0000-000000000007') $$, '42501', 'not authorized', 'access manager cannot revoke access to a deleted matter');
select throws_ok($$ select dashboard_api.set_matter_access('cccccccc-0000-0000-0000-000000000015', '70000000-0000-0000-0000-000000000007', 'read') $$, '42501', 'not authorized', 'access manager cannot grant access to a matter whose parent client is deleted');
select throws_ok($$ select dashboard_api.revoke_matter_access('cccccccc-0000-0000-0000-000000000015', '70000000-0000-0000-0000-000000000007') $$, '42501', 'not authorized', 'access manager cannot revoke access to a matter whose parent client is deleted');

set local request.jwt.claim.sub = '77777777-7777-7777-7777-777777777777';
set local request.jwt.claim.email = 'catalog-lawyer@example.invalid';
set local request.jwt.claims = '{"sub":"77777777-7777-7777-7777-777777777777","email":"catalog-lawyer@example.invalid","role":"authenticated"}';
select throws_ok($$ select dashboard_api.get_access_management_catalog() $$, '42501', 'not authorized', 'non-access-manager cannot call the access-management catalog');
select throws_ok($$ select dashboard_api.set_client_access((select client_id from catalog_created), '80000000-0000-0000-0000-000000000008', 'read') $$, '42501', 'not authorized', 'non-access-manager cannot grant client access');
select throws_ok($$ select dashboard_api.revoke_client_access((select client_id from catalog_created), '80000000-0000-0000-0000-000000000008') $$, '42501', 'not authorized', 'non-access-manager cannot revoke client access');
select throws_ok($$ select dashboard_api.set_matter_access((select matter_id from catalog_created), '80000000-0000-0000-0000-000000000008', 'read') $$, '42501', 'not authorized', 'non-access-manager cannot grant matter access');
select throws_ok($$ select dashboard_api.revoke_matter_access((select matter_id from catalog_created), '80000000-0000-0000-0000-000000000008') $$, '42501', 'not authorized', 'non-access-manager cannot revoke matter access');

select * from finish();
rollback;
