begin;
select plan(178);

-- Test identities are real auth rows, so the actor mapping FK is exercised.
insert into auth.users (id, instance_id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
values
 ('11111111-1111-1111-1111-111111111111','00000000-0000-0000-0000-000000000000','authenticated','authenticated','owner.test@example.invalid','not-used',now(),'{}','{}',now(),now()),
 ('22222222-2222-2222-2222-222222222222','00000000-0000-0000-0000-000000000000','authenticated','authenticated','limited.test@example.invalid','not-used',now(),'{}','{}',now(),now()),
 ('33333333-3333-3333-3333-333333333333','00000000-0000-0000-0000-000000000000','authenticated','authenticated','client.test@example.invalid','not-used',now(),'{}','{}',now(),now()),
 ('44444444-4444-4444-4444-444444444444','00000000-0000-0000-0000-000000000000','authenticated','authenticated','other-org.test@example.invalid','not-used',now(),'{}','{}',now(),now()),
 ('55555555-5555-5555-5555-555555555555','00000000-0000-0000-0000-000000000000','authenticated','authenticated','intake.test@example.invalid','not-used',now(),'{}','{}',now(),now());

insert into legal_ops.organizations (id, slug, name) values
 ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','test-org-a','Test Organization A'),
 ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb','test-org-b','Test Organization B');
insert into legal_ops.actors (id, auth_user_id) values
 ('10000000-0000-0000-0000-000000000001','11111111-1111-1111-1111-111111111111'),
 ('20000000-0000-0000-0000-000000000002','22222222-2222-2222-2222-222222222222'),
 ('30000000-0000-0000-0000-000000000003','33333333-3333-3333-3333-333333333333'),
 ('40000000-0000-0000-0000-000000000004','44444444-4444-4444-4444-444444444444'),
 ('50000000-0000-0000-0000-000000000005','55555555-5555-5555-5555-555555555555');
update legal_ops.actors
set display_name = case id
      when '10000000-0000-0000-0000-000000000001'::uuid then 'Owner Lawyer'
      when '20000000-0000-0000-0000-000000000002'::uuid then 'Limited Lawyer'
      else display_name
    end,
    email = case id
      when '10000000-0000-0000-0000-000000000001'::uuid then 'owner.test@example.invalid'
      when '20000000-0000-0000-0000-000000000002'::uuid then 'limited.test@example.invalid'
      when '30000000-0000-0000-0000-000000000003'::uuid then 'client.test@example.invalid'
      when '40000000-0000-0000-0000-000000000004'::uuid then 'other-org.test@example.invalid'
      when '50000000-0000-0000-0000-000000000005'::uuid then 'intake.test@example.invalid'
    end;
insert into legal_ops.organization_memberships (id, organization_id, actor_id, role_id) select '11000000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '10000000-0000-0000-0000-000000000001', id from legal_ops.roles where slug = 'owner-managing-lawyer';
insert into legal_ops.organization_memberships (id, organization_id, actor_id, role_id) select '22000000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '20000000-0000-0000-0000-000000000002', id from legal_ops.roles where slug = 'lawyer';
insert into legal_ops.organization_memberships (id, organization_id, actor_id, role_id) select '33000000-0000-0000-0000-000000000003', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '30000000-0000-0000-0000-000000000003', id from legal_ops.roles where slug = 'client-reserved';
insert into legal_ops.organization_memberships (id, organization_id, actor_id, role_id) select '40000000-0000-0000-0000-000000000004', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '40000000-0000-0000-0000-000000000004', id from legal_ops.roles where slug = 'lawyer';
insert into legal_ops.organization_memberships (id, organization_id, actor_id, role_id) select '50000000-0000-0000-0000-000000000006', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '10000000-0000-0000-0000-000000000001', id from legal_ops.roles where slug = 'client-reserved';
insert into legal_ops.organization_memberships (id, organization_id, actor_id, role_id) select '55000000-0000-0000-0000-000000000005', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '50000000-0000-0000-0000-000000000005', id from legal_ops.roles where slug = 'appointment-setter-intake';
insert into legal_ops.clients (id, organization_id, display_name, created_by_actor_id) values
 ('aaaaaaaa-0000-0000-0000-000000000001','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','A Client','10000000-0000-0000-0000-000000000001'),
 ('bbbbbbbb-0000-0000-0000-000000000001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb','B Client',null);
insert into legal_ops.matter_types (id, organization_id, slug, name) values ('aaaaaaaa-0000-0000-0000-000000000010','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','family-class','Family Class'), ('00000000-0000-0000-0000-000000000010',null,'global-template','Global template');
insert into legal_ops.matters (id, organization_id, client_id, matter_type_id, reference_number, title, created_by_actor_id) values
 ('aaaaaaaa-0000-0000-0000-000000000002','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','aaaaaaaa-0000-0000-0000-000000000001','aaaaaaaa-0000-0000-0000-000000000010','A-1','A Matter','10000000-0000-0000-0000-000000000001'),
 ('bbbbbbbb-0000-0000-0000-000000000002','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb','bbbbbbbb-0000-0000-0000-000000000001',null,'B-1','B Matter',null);
insert into legal_ops.matter_access (organization_id, matter_id, actor_id, access_level) values
 ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','aaaaaaaa-0000-0000-0000-000000000002','10000000-0000-0000-0000-000000000001','manage'),
 ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','aaaaaaaa-0000-0000-0000-000000000002','30000000-0000-0000-0000-000000000003','read');
insert into legal_ops.document_requirements (id, organization_id, matter_id, document_type, status) values
 ('aaaaaaaa-0000-0000-0000-000000000006','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','aaaaaaaa-0000-0000-0000-000000000002','passport','requested'),
 ('bbbbbbbb-0000-0000-0000-000000000006','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb','bbbbbbbb-0000-0000-0000-000000000002','passport','requested');
insert into legal_ops.dashboard_sessions (id, organization_id, actor_id, matter_id, client_session_id) values ('50000000-0000-0000-0000-000000000005', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '10000000-0000-0000-0000-000000000001', 'aaaaaaaa-0000-0000-0000-000000000002', 'service-action-test'), ('50000000-0000-0000-0000-000000000009', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '10000000-0000-0000-0000-000000000001', null, 'explicit-org-session');
insert into legal_ops.notes (organization_id, client_id, matter_id, body, visibility, created_by_actor_id) values ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','aaaaaaaa-0000-0000-0000-000000000001','aaaaaaaa-0000-0000-0000-000000000002','Internal only','internal','10000000-0000-0000-0000-000000000001');
insert into legal_ops.documents (id, organization_id, client_id, matter_id, document_requirement_id, document_type, title, original_filename, storage_bucket, storage_path, created_by_actor_id) values ('aaaaaaaa-0000-0000-0000-000000000003','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','aaaaaaaa-0000-0000-0000-000000000001','aaaaaaaa-0000-0000-0000-000000000002','aaaaaaaa-0000-0000-0000-000000000006','passport','Passport','passport.pdf','matter-documents','organizations/aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa/clients/aaaaaaaa-0000-0000-0000-000000000001/matters/aaaaaaaa-0000-0000-0000-000000000002/passport/aaaaaaaa-0000-0000-0000-000000000003-passport.pdf','10000000-0000-0000-0000-000000000001');
insert into legal_ops.documents (id, organization_id, client_id, matter_id, document_type, title, original_filename, storage_bucket, storage_path, created_by_actor_id) values ('aaaaaaaa-0000-0000-0000-000000000007','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','aaaaaaaa-0000-0000-0000-000000000001','aaaaaaaa-0000-0000-0000-000000000002','passport','Passport replacement','passport-v2.pdf','matter-documents','organizations/aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa/clients/aaaaaaaa-0000-0000-0000-000000000001/matters/aaaaaaaa-0000-0000-0000-000000000002/passport/aaaaaaaa-0000-0000-0000-000000000007-passport-v2.pdf','10000000-0000-0000-0000-000000000001');
insert into legal_ops.document_versions (id, organization_id, document_id, version_number, storage_bucket, storage_path, original_filename) values ('aaaaaaaa-0000-0000-0000-000000000008','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','aaaaaaaa-0000-0000-0000-000000000007',1,'matter-documents','organizations/aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa/clients/aaaaaaaa-0000-0000-0000-000000000001/matters/aaaaaaaa-0000-0000-0000-000000000002/passport/aaaaaaaa-0000-0000-0000-000000000007-v1.pdf','passport-v2.pdf');
update legal_ops.documents set deleted_at = now() where id = 'aaaaaaaa-0000-0000-0000-000000000007';
insert into storage.objects (bucket_id, name) values ('matter-documents','organizations/aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa/clients/aaaaaaaa-0000-0000-0000-000000000001/matters/aaaaaaaa-0000-0000-0000-000000000002/passport/aaaaaaaa-0000-0000-0000-000000000003-passport.pdf');

-- Relational invariants are tested as the database owner so failures prove the
-- composite foreign keys independently of RLS and SQL privilege denials.
select throws_ok($$ insert into legal_ops.client_access (organization_id, client_id, actor_id) values ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb','aaaaaaaa-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000004') $$, '23503', NULL, 'forged organization is rejected for client access');
select throws_ok($$ insert into legal_ops.matter_access (organization_id, matter_id, actor_id) values ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb','aaaaaaaa-0000-0000-0000-000000000002','40000000-0000-0000-0000-000000000004') $$, '23503', NULL, 'forged organization is rejected for matter access');
select throws_ok($$ insert into legal_ops.matters (organization_id, client_id, reference_number, title) values ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb','aaaaaaaa-0000-0000-0000-000000000001','FORGED-1','Forged matter') $$, '23503', NULL, 'forged organization is rejected for matter client parent');
select throws_ok($$ insert into legal_ops.documents (organization_id, client_id, matter_id, document_type, title, original_filename, storage_bucket, storage_path) values ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb','bbbbbbbb-0000-0000-0000-000000000001','aaaaaaaa-0000-0000-0000-000000000002','passport','Forged document','forged.pdf','matter-documents','forged/document.pdf') $$, '23503', NULL, 'forged organization is rejected for document matter parent');
select throws_ok($$ insert into legal_ops.document_versions (organization_id, document_id, version_number, storage_bucket, storage_path, original_filename) values ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb','aaaaaaaa-0000-0000-0000-000000000003',1,'matter-documents','forged/version.pdf','forged.pdf') $$, '23503', NULL, 'forged organization is rejected for document version parent');
select throws_ok($$ insert into legal_ops.dashboard_sessions (organization_id, actor_id, matter_id, client_session_id) values ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb','20000000-0000-0000-0000-000000000002','bbbbbbbb-0000-0000-0000-000000000002','forged-session') $$, '23503', NULL, 'forged organization is rejected for dashboard session actor parent');
select throws_ok($$ insert into legal_ops.documents (organization_id, client_id, matter_id, document_requirement_id, document_type, title, original_filename, storage_bucket, storage_path) values ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb','bbbbbbbb-0000-0000-0000-000000000001','bbbbbbbb-0000-0000-0000-000000000002','aaaaaaaa-0000-0000-0000-000000000006','passport','Forged requirement document','forged-requirement.pdf','matter-documents','forged/requirement.pdf') $$, '23503', NULL, 'forged organization is rejected for document requirement parent');
select throws_ok($$ update legal_ops.organization_memberships set invited_by_actor_id = '20000000-0000-0000-0000-000000000002' where id = '40000000-0000-0000-0000-000000000004' $$, '23503', NULL, 'forged organization is rejected for membership inviter');
select throws_ok($$ update legal_ops.documents set current_version_id = 'aaaaaaaa-0000-0000-0000-000000000008' where id = 'aaaaaaaa-0000-0000-0000-000000000003' $$, '23503', NULL, 'document current version must belong to the same document and organization');
select throws_ok($$ insert into legal_ops.matters (organization_id, client_id, matter_type_id, reference_number, title) values ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb','bbbbbbbb-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000010','GLOBAL-1','Forged global type matter') $$, '23503', NULL, 'global matter types cannot be attached to an organization-scoped matter');
select is((select count(*)::integer from pg_constraint where connamespace = 'legal_ops'::regnamespace and contype = 'f' and conname like '%_organization_fk'), 66, 'organization-scoped composite foreign key matrix is installed');

set local role authenticated;
set local request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
select is((select count(*)::integer from legal_ops.matters), 0, 'staff without a matter/client grant cannot read a matter');
select is((select count(*)::integer from legal_ops.clients where id = 'bbbbbbbb-0000-0000-0000-000000000001'), 0, 'cross-organization access is denied');
select throws_ok($$ select dashboard_api.authorize_chat_context('bbbbbbbb-0000-0000-0000-000000000002') $$, '42501', 'not authorized for matter', 'unauthorized matter chat context is denied');
select throws_ok($$ select dashboard_api.map_dashboard_session('untrusted-session', 'bbbbbbbb-0000-0000-0000-000000000002') $$, '42501', 'not authorized for matter', 'dashboard session cannot grant unauthorized matter access');
select throws_ok($$ select dashboard_api.authorize_chat_context() $$, '42501', 'active organization context is required', 'organization-level chat context requires an explicit organization');
select is((select count(*)::integer from storage.objects where bucket_id = 'matter-documents'), 0, 'unauthorized user cannot select a document Storage object');
select is(dashboard_api.get_user_documents(), '[]'::jsonb, 'staff without a grant cannot list document metadata');
select throws_ok($$ select dashboard_api.get_document_download_manifest('aaaaaaaa-0000-0000-0000-000000000003') $$, '42501', 'document not found or not authorized', 'staff without a grant cannot resolve a document download manifest');
select is(dashboard_api.get_user_consultations(), '[]'::jsonb, 'staff without a grant cannot list consultations');
select is(dashboard_api.get_users_and_access(), '[]'::jsonb, 'viewer without members.manage cannot enumerate users or access grants');
select throws_ok($$ select dashboard_api.update_membership('11000000-0000-0000-0000-000000000001', 'lawyer', 'active') $$, '42501', 'not authorized', 'unprivileged user cannot manage memberships');
select throws_ok($$ select dashboard_api.set_client_access('aaaaaaaa-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', 'read') $$, '42501', 'not authorized', 'unprivileged user cannot manage client access');
select throws_ok($$ select count(*) from legal_ops.webhook_events $$, '42501', 'permission denied for table webhook_events', 'deferred webhook events are default-deny without an integration-management grant');
select throws_ok($$ select count(*) from legal_ops.sync_cursors $$, '42501', 'permission denied for table sync_cursors', 'deferred sync cursors are default-deny without an integration-management grant');

set local request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
select is((select count(*)::integer from legal_ops.notes), 0, 'client-granted actor cannot read internal notes');
select is((dashboard_api.get_matter_workspace('aaaaaaaa-0000-0000-0000-000000000002')->'notes'), '[]'::jsonb, 'client workspace never includes internal notes');
select is(jsonb_array_length(dashboard_api.get_user_documents()), 1, 'authorized client can list only its document metadata');
select throws_ok($$ select dashboard_api.create_client('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Unauthorized client', null) $$, '42501', 'not authorized', 'client actor cannot create a client');
select throws_ok($$ select dashboard_api.create_matter('aaaaaaaa-0000-0000-0000-000000000001', 'UNAUTHORIZED-1', 'Unauthorized matter', 'aaaaaaaa-0000-0000-0000-000000000010') $$, '42501', 'not authorized', 'client actor cannot create a matter');
select is((dashboard_api.get_user_matters()->0->'assigned_staff'), '[]'::jsonb, 'client matter list does not disclose assigned staff');
select is(legal_ops.document_object_authorized('matter-documents', 'organizations/aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa/clients/aaaaaaaa-0000-0000-0000-000000000001/matters/aaaaaaaa-0000-0000-0000-000000000002/passport/aaaaaaaa-0000-0000-0000-000000000003-passport.pdf'), false, 'pending document objects cannot be selected or signed');
select is((select count(*)::integer from storage.objects where bucket_id = 'matter-documents'), 0, 'authorized reader cannot select a pending object');
select throws_ok($$ delete from storage.objects where bucket_id = 'matter-documents' and name = 'organizations/aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa/clients/aaaaaaaa-0000-0000-0000-000000000001/matters/aaaaaaaa-0000-0000-0000-000000000002/passport/aaaaaaaa-0000-0000-0000-000000000003-passport.pdf' $$, '42501', NULL, 'read-only matter access cannot mutate a pending object');
select throws_ok($$ insert into legal_ops.agent_actions (organization_id, actor_id, matter_id, action_type, status) values ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','10000000-0000-0000-0000-000000000001','aaaaaaaa-0000-0000-0000-000000000002','spoof','requested') $$, '42501', 'permission denied for table agent_actions', 'browser actor spoofing is denied before RLS');

set local request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
select lives_ok($$ select dashboard_api.finalize_document_upload('aaaaaaaa-0000-0000-0000-000000000003') $$, 'authorized writer can finalize the exact pending private object without exposing it');
select is((select status from legal_ops.document_requirements where id = 'aaaaaaaa-0000-0000-0000-000000000006'), 'received', 'finalization marks the linked requested requirement received');
select is((dashboard_api.get_document_readiness('aaaaaaaa-0000-0000-0000-000000000002')->0->>'document_id')::uuid, 'aaaaaaaa-0000-0000-0000-000000000003'::uuid, 'authorized matter readiness includes the linked uploaded document');
select is((dashboard_api.get_user_documents()->0->>'document_requirement_id')::uuid, 'aaaaaaaa-0000-0000-0000-000000000006'::uuid, 'document list exposes the explicit requirement link');
select is(dashboard_api.get_user_documents()->0 ? 'storage_path', false, 'document list does not expose a Storage path');
select is(dashboard_api.get_user_documents()->0 ? 'bucket', false, 'document list does not expose a Storage bucket');
select is((dashboard_api.get_user_documents()->0->'version_history'->0->>'version_number')::integer, 1, 'document list includes RLS-safe newest-first version history');
select is(dashboard_api.get_user_documents()->0->'version_history'->0 ? 'storage_path', false, 'document version history does not expose Storage paths or signed URLs');
select is((dashboard_api.get_matter_workspace('aaaaaaaa-0000-0000-0000-000000000002')->'documents'->0->'version_history'->0->>'filename'), 'passport.pdf', 'matter workspace includes document version history');
select is((dashboard_api.get_matter_workspace('aaaaaaaa-0000-0000-0000-000000000002')->'documents'->0) ? 'storage_path', false, 'matter workspace documents do not expose Storage paths');
select is((dashboard_api.get_matter_workspace('aaaaaaaa-0000-0000-0000-000000000002')->'documents'->0) ? 'bucket', false, 'matter workspace documents do not expose Storage buckets');
select is((dashboard_api.get_deleted_documents()->0) ? 'storage_path', false, 'deleted document list does not expose Storage paths');
select is((dashboard_api.get_deleted_documents()->0) ? 'bucket', false, 'deleted document list does not expose Storage buckets');
select is((dashboard_api.get_document_download_manifest('aaaaaaaa-0000-0000-0000-000000000003')->>'id')::uuid, 'aaaaaaaa-0000-0000-0000-000000000003'::uuid, 'authorized user can resolve only the requested document download manifest');
select is(dashboard_api.get_document_download_manifest('aaaaaaaa-0000-0000-0000-000000000003') ? 'storage_path', true, 'authorized download manifest exposes the exact private Storage path');
select is(dashboard_api.get_document_download_manifest('aaaaaaaa-0000-0000-0000-000000000003') ? 'bucket', true, 'authorized download manifest exposes the private Storage bucket');
select lives_ok($$ select dashboard_api.create_task('aaaaaaaa-0000-0000-0000-000000000002', 'Await client passport', null, null, 'Waiting for passport copy') $$, 'task with blocker starts blocked');
select is((select status from legal_ops.tasks where title = 'Await client passport'), 'blocked', 'task blocker contract marks a blocked task');
select lives_ok($$ select dashboard_api.create_task('aaaaaaaa-0000-0000-0000-000000000002', 'Urgent filing', null, null, null, 'urgent') $$, 'task creation accepts a validated priority');
select is((select priority from legal_ops.tasks where title = 'Urgent filing'), 'urgent', 'task creation persists selected priority');
select throws_ok($$ select dashboard_api.create_task('aaaaaaaa-0000-0000-0000-000000000002', 'Invalid priority', null, null, null, 'immediate') $$, '22023', 'invalid task priority', 'task creation rejects an invalid priority');
select lives_ok($$ select dashboard_api.create_deadline('aaaaaaaa-0000-0000-0000-000000000002', ' Filing due ', now() + interval '1 day') $$, 'deadline creation accepts a nonblank title and due date');
select is((select title from legal_ops.deadlines where title = 'Filing due'), 'Filing due', 'deadline title is trimmed before storage');
select throws_ok($$ select dashboard_api.create_deadline('aaaaaaaa-0000-0000-0000-000000000002', ' ', null) $$, '22023', 'invalid deadline title', 'deadline creation rejects a blank title before a missing due date');
select lives_ok($$ select dashboard_api.update_task_status((select id from legal_ops.tasks where title = 'Await client passport'), 'open') $$, 'unblocking clears blocker detail');
select throws_ok($$ select dashboard_api.update_task_status((select id from legal_ops.tasks where title = 'Await client passport'), 'blocked') $$, '22023', 'blocked tasks require blocker detail', 'a cleared blocker cannot transition back to blocked without detail');
set local request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
select is((select count(*)::integer from storage.objects where bucket_id = 'matter-documents'), 1, 'authorized reader can retrieve an uploaded object');
set local request.jwt.claim.sub = '44444444-4444-4444-4444-444444444444';
select throws_ok($$ select dashboard_api.get_document_download_manifest('aaaaaaaa-0000-0000-0000-000000000003') $$, '42501', 'document not found or not authorized', 'cross-organization user cannot resolve a document download manifest');
set local request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
select lives_ok($$ select dashboard_api.soft_delete_document('aaaaaaaa-0000-0000-0000-000000000003') $$, 'authorized staff can soft-delete document metadata');
set local request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
select is((select count(*)::integer from storage.objects where bucket_id = 'matter-documents'), 0, 'soft-deleted document objects cannot be retrieved');
set local request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
select lives_ok($$ select dashboard_api.restore_document('aaaaaaaa-0000-0000-0000-000000000003') $$, 'authorized staff can restore soft-deleted document metadata');
set local request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
select is((select count(*)::integer from storage.objects where bucket_id = 'matter-documents'), 1, 'restored uploaded document objects are readable again');

set local request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
select is(to_regprocedure('dashboard_api.record_agent_action(uuid,text,text,jsonb,jsonb,text,uuid)'), null::regprocedure, 'ambiguous browser agent action writer is not exposed');
select throws_ok($$ select dashboard_api.record_server_agent_action('11111111-1111-1111-1111-111111111111', 'ffffffff-ffff-ffff-ffff-ffffffffffff', 'test.server_spoof', 'requested', 'aaaaaaaa-0000-0000-0000-000000000002') $$, '42501', 'permission denied for function record_server_agent_action', 'browser cannot invoke service-only agent action writer');
select is(has_function_privilege('authenticated', 'legal_ops.record_server_agent_action(uuid,uuid,text,text,uuid,jsonb,text,text)'::regprocedure, 'execute'), false, 'authenticated has no private server action writer privilege');
select is(dashboard_api.get_recent_caroline_actions(), '[]'::jsonb, 'activity list is safely empty without a server-recorded action');
select lives_ok($$ select dashboard_api.get_dashboard_summary() $$, 'owner can execute dashboard summary');
select lives_ok($$ select dashboard_api.get_user_clients() $$, 'owner can execute client list');
select lives_ok($$ select dashboard_api.get_user_matters() $$, 'owner can execute matter list');
select is((dashboard_api.get_user_matters()->0->>'client_id')::uuid, 'aaaaaaaa-0000-0000-0000-000000000001'::uuid, 'matter list exposes client id for client filtering');
select is((dashboard_api.get_user_matters()->0->>'matter_type_id')::uuid, 'aaaaaaaa-0000-0000-0000-000000000010'::uuid, 'matter list exposes matter type id for type filtering');
select is(dashboard_api.get_user_matters()->0->>'matter_type_name', 'Family Class', 'matter list exposes matter type name');
select is(dashboard_api.get_user_matters()->0->'assigned_staff'->0->>'actor_id', '10000000-0000-0000-0000-000000000001', 'staff matter list exposes only authorized assigned-staff summary');
select lives_ok($$ select dashboard_api.get_user_consultations() $$, 'owner can execute consultation list');
select is(jsonb_array_length(dashboard_api.get_user_organizations()), 2, 'multi-organization user receives an explicit active organization selector');
select is((dashboard_api.authorize_chat_context(null, 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb')->>'organization_id')::uuid, 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb'::uuid, 'organization-level chat context uses the explicit selected organization');
select lives_ok($$ select dashboard_api.map_dashboard_session('explicit-org-session', null, 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb') $$, 'explicit organization-level session is mapped without ambiguity');
select throws_ok($$ select dashboard_api.authorize_chat_context('aaaaaaaa-0000-0000-0000-000000000002', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb') $$, '22023', 'organization does not match selected context', 'chat context rejects a supplied organization that mismatches the matter');
select throws_ok($$ select dashboard_api.map_dashboard_session('mismatched-org-session', 'aaaaaaaa-0000-0000-0000-000000000002', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb') $$, '22023', 'organization does not match matter', 'session mapping rejects a supplied organization that mismatches the matter');
create temporary table created_via_dashboard (client_id uuid not null, matter_id uuid);
select lives_ok($$ insert into created_via_dashboard (client_id) select dashboard_api.create_client('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'RLS create client', 'rls-create-client@example.invalid') $$, 'owner can create a client despite the new row not yet satisfying the client read policy');
select is((select count(*)::integer from legal_ops.clients c join created_via_dashboard created on created.client_id = c.id where c.organization_id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa' and c.display_name = 'RLS create client'), 1, 'create_client returns the persisted client id');
select is((select count(*)::integer from legal_ops.client_access ca join created_via_dashboard created on created.client_id = ca.client_id where ca.actor_id = '10000000-0000-0000-0000-000000000001' and ca.access_level = 'manage'), 1, 'create_client grants the creator manage access before returning');
select lives_ok($$ update created_via_dashboard set matter_id = dashboard_api.create_matter(client_id, 'RLS-CREATE-1', 'RLS create matter', 'aaaaaaaa-0000-0000-0000-000000000010') $$, 'owner can create a matter despite the new row not yet satisfying the matter read policy');
select is((select count(*)::integer from legal_ops.matters m join created_via_dashboard created on created.matter_id = m.id where m.client_id = created.client_id and m.reference_number = 'RLS-CREATE-1'), 1, 'create_matter returns the persisted matter id');
select is((select count(*)::integer from legal_ops.matter_access ma join created_via_dashboard created on created.matter_id = ma.matter_id where ma.actor_id = '10000000-0000-0000-0000-000000000001' and ma.access_level = 'manage'), 1, 'create_matter grants the creator manage access before returning');
select is(jsonb_array_length(dashboard_api.get_users_and_access()), 4, 'membership manager sees the intake role without record access');
set local request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
set local request.jwt.claim.email = 'limited.test@example.invalid';
set local request.jwt.claims = '{"sub":"22222222-2222-2222-2222-222222222222","email":"limited.test@example.invalid","role":"authenticated"}';
select is(legal_ops.has_permission('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'access.manage'), false, 'lawyer creator role has no access.manage');
create temporary table lawyer_created (client_id uuid not null, matter_id uuid not null);
select lives_ok($$ insert into lawyer_created (client_id, matter_id) select client_id, dashboard_api.create_matter(client_id, 'LAWYER-CREATE-1', 'Lawyer-created matter', 'aaaaaaaa-0000-0000-0000-000000000010') from (select dashboard_api.create_client('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Lawyer-created client', null) as client_id) created $$, 'clients.create and matters.create role can create a client and matter without access.manage');
select is((select count(*)::integer from legal_ops.client_access grant_row join lawyer_created created on created.client_id = grant_row.client_id where grant_row.actor_id = '20000000-0000-0000-0000-000000000002' and grant_row.granted_by_actor_id = '20000000-0000-0000-0000-000000000002' and grant_row.access_level = 'manage' and grant_row.expires_at is null), 1, 'lawyer creator receives exactly its own client manage grant');
select is((select count(*)::integer from legal_ops.matter_access grant_row join lawyer_created created on created.matter_id = grant_row.matter_id where grant_row.actor_id = '20000000-0000-0000-0000-000000000002' and grant_row.granted_by_actor_id = '20000000-0000-0000-0000-000000000002' and grant_row.access_level = 'manage' and grant_row.expires_at is null), 1, 'lawyer creator receives exactly its own matter manage grant');
select is((select count(*)::integer from legal_ops.client_access grant_row join lawyer_created created on created.client_id = grant_row.client_id where grant_row.actor_id <> '20000000-0000-0000-0000-000000000002'), 0, 'creator bootstrap does not grant client access to another actor');
select is((select count(*)::integer from legal_ops.matter_access grant_row join lawyer_created created on created.matter_id = grant_row.matter_id where grant_row.actor_id <> '20000000-0000-0000-0000-000000000002'), 0, 'creator bootstrap does not grant matter access to another actor');
select throws_ok($$ insert into legal_ops.client_access (organization_id, client_id, actor_id, access_level, granted_by_actor_id) select 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', client_id, '10000000-0000-0000-0000-000000000001', 'manage', '20000000-0000-0000-0000-000000000002' from lawyer_created $$, '42501', NULL, 'creator cannot grant current client access to another actor');
select throws_ok($$ insert into legal_ops.matter_access (organization_id, matter_id, actor_id, access_level, granted_by_actor_id) select 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', matter_id, '10000000-0000-0000-0000-000000000001', 'manage', '20000000-0000-0000-0000-000000000002' from lawyer_created $$, '42501', NULL, 'creator cannot grant current matter access to another actor');
select throws_ok($$ insert into legal_ops.client_access (organization_id, client_id, actor_id, access_level, granted_by_actor_id) values ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'aaaaaaaa-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000002', 'manage', '20000000-0000-0000-0000-000000000002') $$, '42501', NULL, 'creator cannot self-grant an arbitrary historical client');
select throws_ok($$ insert into legal_ops.matter_access (organization_id, matter_id, actor_id, access_level, granted_by_actor_id) values ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'aaaaaaaa-0000-0000-0000-000000000002', '20000000-0000-0000-0000-000000000002', 'manage', '20000000-0000-0000-0000-000000000002') $$, '42501', NULL, 'matter creator permission cannot self-grant an arbitrary historical matter');
select lives_ok($$ update legal_ops.matter_access set actor_id = '10000000-0000-0000-0000-000000000001' where matter_id = (select matter_id from lawyer_created) and actor_id = '20000000-0000-0000-0000-000000000002' $$, 'matter creator update attempt is filtered by access.manage');
select is((select count(*)::integer from legal_ops.matter_access grant_row join lawyer_created created on created.matter_id = grant_row.matter_id where grant_row.actor_id = '20000000-0000-0000-0000-000000000002'), 1, 'matter creator cannot update its bootstrap grant into another actor grant');
select lives_ok($$ delete from legal_ops.matter_access where matter_id = (select matter_id from lawyer_created) and actor_id = '20000000-0000-0000-0000-000000000002' $$, 'matter creator delete attempt is filtered by access.manage');
select is((select count(*)::integer from legal_ops.matter_access grant_row join lawyer_created created on created.matter_id = grant_row.matter_id where grant_row.actor_id = '20000000-0000-0000-0000-000000000002'), 1, 'matter creator cannot delete its bootstrap grant');
set local request.jwt.claim.sub = '55555555-5555-5555-5555-555555555555';
set local request.jwt.claim.email = 'intake.test@example.invalid';
set local request.jwt.claims = '{"sub":"55555555-5555-5555-5555-555555555555","email":"intake.test@example.invalid","role":"authenticated"}';
select is(legal_ops.has_permission('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'access.manage'), false, 'appointment-setter/intake has no access.manage');
create temporary table intake_created (client_id uuid not null);
select lives_ok($$ insert into intake_created (client_id) select dashboard_api.create_client('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Intake-created client', 'intake-created@example.invalid') $$, 'appointment-setter/intake can create a client with its initial contact without clients.write');
select is((select count(*)::integer from legal_ops.client_access grant_row join intake_created created on created.client_id = grant_row.client_id where grant_row.actor_id = '50000000-0000-0000-0000-000000000005' and grant_row.granted_by_actor_id = '50000000-0000-0000-0000-000000000005' and grant_row.access_level = 'manage' and grant_row.expires_at is null), 1, 'appointment-setter/intake receives only its own client manage grant');
select is((select count(*)::integer from legal_ops.contacts contact join intake_created created on created.client_id = contact.client_id where contact.full_name = 'Intake-created client' and contact.email = 'intake-created@example.invalid' and contact.created_by_actor_id = '50000000-0000-0000-0000-000000000005'), 1, 'appointment-setter/intake creation writes the matching initial contact');
select throws_ok($$ insert into legal_ops.contacts (organization_id, client_id, full_name, email, created_by_actor_id) select 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', client_id, 'Second intake contact', 'second-intake@example.invalid', '50000000-0000-0000-0000-000000000005' from intake_created $$, '42501', NULL, 'appointment-setter/intake cannot add a later contact without clients.write');
set local request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
set local request.jwt.claim.email = 'owner.test@example.invalid';
set local request.jwt.claims = '{"sub":"11111111-1111-1111-1111-111111111111","email":"owner.test@example.invalid","role":"authenticated"}';
reset role;
insert into legal_ops.client_access (organization_id, client_id, actor_id, access_level, granted_by_actor_id)
select 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', client_id, '10000000-0000-0000-0000-000000000001', 'manage', '10000000-0000-0000-0000-000000000001'
from lawyer_created;
set local role authenticated;
set local request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
set local request.jwt.claim.email = 'owner.test@example.invalid';
set local request.jwt.claims = '{"sub":"11111111-1111-1111-1111-111111111111","email":"owner.test@example.invalid","role":"authenticated"}';
select lives_ok($$ select dashboard_api.revoke_client_access((select client_id from lawyer_created), '20000000-0000-0000-0000-000000000002') $$, 'access manager can revoke the creator client grant');
select lives_ok($$ select dashboard_api.revoke_matter_access((select matter_id from lawyer_created), '20000000-0000-0000-0000-000000000002') $$, 'access manager can revoke the creator matter grant');
reset role;
update legal_ops.clients set created_at = transaction_timestamp() - interval '1 hour' where id = (select client_id from lawyer_created);
update legal_ops.matters set created_at = transaction_timestamp() - interval '1 hour' where id = (select matter_id from lawyer_created);
update legal_ops.audit_events set occurred_at = transaction_timestamp() - interval '1 hour' where entity_id in ((select client_id from lawyer_created), (select matter_id from lawyer_created)) and event_type in ('clients.insert', 'matters.insert');
set local role authenticated;
set local request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
set local request.jwt.claim.email = 'limited.test@example.invalid';
set local request.jwt.claims = '{"sub":"22222222-2222-2222-2222-222222222222","email":"limited.test@example.invalid","role":"authenticated"}';
select throws_ok($$ insert into legal_ops.client_access (organization_id, client_id, actor_id, access_level, granted_by_actor_id) select 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', client_id, '20000000-0000-0000-0000-000000000002', 'manage', '20000000-0000-0000-0000-000000000002' from lawyer_created $$, '42501', NULL, 'old client creator ownership cannot restore a revoked grant');
select throws_ok($$ insert into legal_ops.matter_access (organization_id, matter_id, actor_id, access_level, granted_by_actor_id) select 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', matter_id, '20000000-0000-0000-0000-000000000002', 'manage', '20000000-0000-0000-0000-000000000002' from lawyer_created $$, '42501', NULL, 'old matter creator ownership cannot restore a revoked grant');
set local request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
set local request.jwt.claim.email = 'owner.test@example.invalid';
set local request.jwt.claims = '{"sub":"11111111-1111-1111-1111-111111111111","email":"owner.test@example.invalid","role":"authenticated"}';
select lives_ok($$ select dashboard_api.get_user_documents() $$, 'owner can execute document metadata list');
select lives_ok($$ select dashboard_api.get_users_and_access() $$, 'owner can execute users and access list');
select lives_ok($$ select dashboard_api.get_client_workspace('aaaaaaaa-0000-0000-0000-000000000001') $$, 'owner can execute enriched client workspace');
select lives_ok($$ select dashboard_api.get_matter_workspace('aaaaaaaa-0000-0000-0000-000000000002') $$, 'owner can execute enriched matter workspace');
select lives_ok($$ select dashboard_api.get_open_tasks() $$, 'owner can execute labeled open tasks');
select lives_ok($$ select dashboard_api.get_upcoming_deadlines() $$, 'owner can execute upcoming deadlines');
select lives_ok($$ select dashboard_api.get_document_readiness() $$, 'owner can execute document readiness');
select lives_ok($$ select dashboard_api.get_recent_caroline_actions() $$, 'owner can execute Caroline activity');
select lives_ok($$ select dashboard_api.get_audit_timeline('aaaaaaaa-0000-0000-0000-000000000002') $$, 'owner can execute audit timeline');
select is(jsonb_array_length(dashboard_api.get_users_and_access()), 4, 'membership manager receives only authorized organization users and grants');
select lives_ok($$ select dashboard_api.update_membership((select id from legal_ops.organization_memberships where actor_id = '20000000-0000-0000-0000-000000000002' and organization_id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'), 'lawyer', 'active') $$, 'membership manager can set role and active status');
select throws_ok($$ select dashboard_api.update_membership('40000000-0000-0000-0000-000000000004', 'lawyer', 'suspended') $$, '42501', 'not authorized', 'membership manager cannot change a cross-organization membership');
select throws_ok($$ select dashboard_api.update_membership((select id from legal_ops.organization_memberships where actor_id = '10000000-0000-0000-0000-000000000001' and organization_id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'), 'owner-managing-lawyer', 'suspended') $$, '42501', 'cannot remove the last active membership manager', 'last active membership manager cannot be suspended');
select lives_ok($$ select dashboard_api.update_membership((select id from legal_ops.organization_memberships where actor_id = '20000000-0000-0000-0000-000000000002' and organization_id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'), 'owner-managing-lawyer', 'active') $$, 'membership manager can add a second active owner');
select throws_ok($$ select dashboard_api.update_membership((select id from legal_ops.organization_memberships where actor_id = '10000000-0000-0000-0000-000000000001' and organization_id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'), 'owner-managing-lawyer', 'suspended') $$, '42501', 'cannot suspend or revoke your own membership', 'membership manager cannot suspend their own membership');
select lives_ok($$ select dashboard_api.update_membership((select id from legal_ops.organization_memberships where actor_id = '20000000-0000-0000-0000-000000000002' and organization_id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'), 'lawyer', 'active') $$, 'membership manager can demote another owner while retaining one active owner');
select lives_ok($$ select dashboard_api.update_membership((select id from legal_ops.organization_memberships where actor_id = '10000000-0000-0000-0000-000000000001' and organization_id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'), 'administrator', 'active') $$, 'sole membership manager can change from Owner to Administrator');
select is((select r.slug from legal_ops.organization_memberships m join legal_ops.roles r on r.id = m.role_id where m.actor_id = '10000000-0000-0000-0000-000000000001' and m.organization_id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'), 'administrator', 'Administrator role is persisted for the sole membership manager');
select lives_ok($$ select dashboard_api.update_membership((select id from legal_ops.organization_memberships where actor_id = '10000000-0000-0000-0000-000000000001' and organization_id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'), 'owner-managing-lawyer', 'active') $$, 'sole membership manager can change back from Administrator to Owner');
select lives_ok($$ select dashboard_api.set_client_access('aaaaaaaa-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000002', 'read') $$, 'membership manager can grant client access to an active organization member');
select throws_ok($$ select dashboard_api.set_client_access('aaaaaaaa-0000-0000-0000-000000000001', '40000000-0000-0000-0000-000000000004', 'read') $$, '22023', 'invalid client access target', 'client access target must belong to the same organization');
select throws_ok($$ select dashboard_api.set_client_access('bbbbbbbb-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000002', 'read') $$, '42501', 'not authorized', 'membership manager cannot grant cross-organization client access');
select lives_ok($$ select dashboard_api.revoke_client_access('aaaaaaaa-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000002') $$, 'membership manager can revoke client access');
select is((select count(*)::integer from legal_ops.client_access where client_id = 'aaaaaaaa-0000-0000-0000-000000000001' and actor_id = '20000000-0000-0000-0000-000000000002'), 0, 'revoked client access no longer exists');
select lives_ok($$ select dashboard_api.set_matter_access('aaaaaaaa-0000-0000-0000-000000000002', '20000000-0000-0000-0000-000000000002', 'write') $$, 'membership manager can grant matter access to an active organization member');
select throws_ok($$ select dashboard_api.set_matter_access('aaaaaaaa-0000-0000-0000-000000000002', '40000000-0000-0000-0000-000000000004', 'read') $$, '22023', 'invalid matter access target', 'matter access target must belong to the same organization');
select throws_ok($$ select dashboard_api.set_matter_access('bbbbbbbb-0000-0000-0000-000000000002', '20000000-0000-0000-0000-000000000002', 'read') $$, '42501', 'not authorized', 'membership manager cannot grant cross-organization matter access');
select lives_ok($$ select dashboard_api.revoke_matter_access('aaaaaaaa-0000-0000-0000-000000000002', '20000000-0000-0000-0000-000000000002') $$, 'membership manager can revoke matter access');
select is((select count(*)::integer from legal_ops.matter_access where matter_id = 'aaaaaaaa-0000-0000-0000-000000000002' and actor_id = '20000000-0000-0000-0000-000000000002'), 0, 'revoked matter access no longer exists');
select is((dashboard_api.register_document('aaaaaaaa-0000-0000-0000-000000000002', 'identity', 'Identity document', 'matter-documents', 'identity.pdf', 'application/pdf', 42, 'abc123', 'confidential')->>'upload_status'), 'pending', 'document registration returns a pending upload manifest without a false upload record');
select throws_ok($$ select dashboard_api.finalize_document_upload((select id from legal_ops.documents where original_filename = 'identity.pdf' limit 1)) $$, '42501', 'matching private object is not available', 'finalization fails before the private object exists');
select is((dashboard_api.register_document('aaaaaaaa-0000-0000-0000-000000000002', 'metadata-check', 'Metadata check', 'matter-documents', 'metadata.pdf', 'application/pdf', 42, null, 'confidential')->>'upload_status'), 'pending', 'metadata integrity test document is registered pending');
select lives_ok($$ insert into storage.objects (bucket_id, name, metadata) select storage_bucket, storage_path, '{"size":41,"mimetype":"text/plain"}'::jsonb from legal_ops.documents where original_filename = 'metadata.pdf' $$, 'writer can stage a matching private pending object with Storage metadata');
select throws_ok($$ select dashboard_api.finalize_document_upload((select id from legal_ops.documents where original_filename = 'metadata.pdf')) $$, '22023', 'uploaded object size does not match registered document', 'finalization rejects a Storage size mismatch');
reset role;
update storage.objects set metadata = '{"mimetype":"application/pdf"}'::jsonb where name = (select storage_path from legal_ops.documents where original_filename = 'metadata.pdf');
set local role authenticated;
set local request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
select throws_ok($$ select dashboard_api.finalize_document_upload((select id from legal_ops.documents where original_filename = 'metadata.pdf')) $$, '22023', 'uploaded object metadata is missing size', 'finalization fails closed when registered size metadata is absent');
reset role;
update storage.objects set metadata = '{"size":42,"mimetype":"text/plain"}'::jsonb where name = (select storage_path from legal_ops.documents where original_filename = 'metadata.pdf');
set local role authenticated;
set local request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
select throws_ok($$ select dashboard_api.finalize_document_upload((select id from legal_ops.documents where original_filename = 'metadata.pdf')) $$, '22023', 'uploaded object MIME type does not match registered document', 'finalization rejects a Storage MIME type mismatch');
select is((dashboard_api.register_document('aaaaaaaa-0000-0000-0000-000000000002', 'metadata-mime', 'Metadata MIME check', 'matter-documents', 'metadata-mime.pdf', 'application/pdf', null, null, 'confidential')->>'upload_status'), 'pending', 'missing MIME metadata test document is registered pending');
select lives_ok($$ insert into storage.objects (bucket_id, name, metadata) select storage_bucket, storage_path, '{"size":42}'::jsonb from legal_ops.documents where original_filename = 'metadata-mime.pdf' $$, 'writer can stage a pending object missing MIME metadata');
select throws_ok($$ select dashboard_api.finalize_document_upload((select id from legal_ops.documents where original_filename = 'metadata-mime.pdf')) $$, '22023', 'uploaded object metadata is missing MIME type', 'finalization fails closed when registered MIME metadata is absent');
select is((select actor_id from legal_ops.audit_events where entity_type = 'documents' and entity_id = (select id from legal_ops.documents where original_filename = 'identity.pdf' limit 1) order by occurred_at desc limit 1), '10000000-0000-0000-0000-000000000001'::uuid, 'audit attribution is derived from the authenticated actor');

set local request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
set local request.jwt.claim.email = 'limited.test@example.invalid';
select throws_ok($$ select dashboard_api.prepare_invitation('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'client.test@example.invalid', 'lawyer', 'valid-invitation-token-01234567', now() + interval '1 day') $$, '42501', 'not authorized', 'user without members.manage cannot create an invitation');
set local request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
set local request.jwt.claim.email = 'owner.test@example.invalid';
select is((dashboard_api.prepare_invitation('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'client.test@example.invalid', 'lawyer', 'valid-invitation-token-01234567', now() + interval '1 day')->>'should_send')::boolean, true, 'first invitation preparation creates one pending delivery');
select is((dashboard_api.prepare_invitation('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'client.test@example.invalid', 'lawyer', 'retry-invitation-token-0123456789', now() + interval '2 days')->>'should_send')::boolean, false, 'repeat invitation preparation is an idempotent no-op');
select is((select count(*)::integer from legal_ops.invitations where organization_id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa' and email = 'client.test@example.invalid' and status = 'pending'), 1, 'invitation retry leaves one pending invitation');
select is((select invitation_token_hash = encode(extensions.digest('valid-invitation-token-01234567', 'sha256'), 'hex') from legal_ops.invitations where organization_id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa' and email = 'client.test@example.invalid' and status = 'pending'), true, 'repeat preparation never rotates the pending invitation token');
set local request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
set local request.jwt.claim.email = 'client.test@example.invalid';
set local request.jwt.claims = '{"sub":"33333333-3333-3333-3333-333333333333","email":"client.test@example.invalid","role":"authenticated"}';
select is((dashboard_api.accept_invitation('valid-invitation-token-01234567')->>'organization_id')::uuid, 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'::uuid, 'acceptance derives organization and role from the matched JWT email invitation');
select throws_ok($$ select dashboard_api.accept_invitation('valid-invitation-token-01234567') $$, '42501', 'invalid, expired, or consumed invitation', 'accepted invitation tokens cannot be replayed');

set local request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
set local request.jwt.claim.email = 'owner.test@example.invalid';
set local request.jwt.claims = '{"sub":"11111111-1111-1111-1111-111111111111","email":"owner.test@example.invalid","role":"authenticated"}';
select lives_ok($$ select dashboard_api.prepare_invitation('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'other-org.test@example.invalid', 'lawyer', 'email-mismatch-token-0123456789', now() + interval '1 day') $$, 'membership manager can issue a separate pending invitation');
set local request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
set local request.jwt.claim.email = 'client.test@example.invalid';
set local request.jwt.claims = '{"sub":"33333333-3333-3333-3333-333333333333","email":"client.test@example.invalid","role":"authenticated"}';
select throws_ok($$ select dashboard_api.accept_invitation('email-mismatch-token-0123456789') $$, '42501', 'invalid, expired, or consumed invitation', 'invitation acceptance rejects a mismatched JWT email');
set local request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
set local request.jwt.claim.email = 'owner.test@example.invalid';
set local request.jwt.claims = '{"sub":"11111111-1111-1111-1111-111111111111","email":"owner.test@example.invalid","role":"authenticated"}';
select lives_ok($$ select dashboard_api.mark_invitation_delivery_failed((select id from legal_ops.invitations where invitation_token_hash = encode(extensions.digest('email-mismatch-token-0123456789', 'sha256'), 'hex'))) $$, 'delivery failure revokes only the prepared pending invitation');
select is((select status from legal_ops.invitations where invitation_token_hash = encode(extensions.digest('email-mismatch-token-0123456789', 'sha256'), 'hex')), 'revoked', 'delivery failure cleanup leaves no pending invitation');
select lives_ok($$ select dashboard_api.prepare_invitation('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'other-org.test@example.invalid', 'lawyer', 'expired-token-value-0123456789', now() + interval '1 day') $$, 'delivery failure cleanup enables a fresh preparation');
reset role;
update legal_ops.invitations set expires_at = now() - interval '1 minute' where invitation_token_hash = encode(extensions.digest('expired-token-value-0123456789', 'sha256'), 'hex');
set local role authenticated;
set local request.jwt.claim.sub = '44444444-4444-4444-4444-444444444444';
set local request.jwt.claim.email = 'other-org.test@example.invalid';
set local request.jwt.claims = '{"sub":"44444444-4444-4444-4444-444444444444","email":"other-org.test@example.invalid","role":"authenticated"}';
select throws_ok($$ select dashboard_api.accept_invitation('expired-token-value-0123456789') $$, '42501', 'invalid, expired, or consumed invitation', 'expired invitation acceptance is rejected');

set local request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
set local request.jwt.claim.email = 'owner.test@example.invalid';
set local request.jwt.claims = '{"sub":"11111111-1111-1111-1111-111111111111","email":"owner.test@example.invalid","role":"authenticated"}';
select lives_ok($$ select dashboard_api.prepare_invitation('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'client.test@example.invalid', 'lawyer', 'stale-revoked-token-0123456789', now() + interval '1 day') $$, 'membership manager can issue a follow-up invitation before revocation');
select lives_ok($$ select dashboard_api.update_membership((select id from legal_ops.organization_memberships where organization_id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa' and actor_id = '30000000-0000-0000-0000-000000000003'), 'lawyer', 'revoked') $$, 'membership revocation invalidates a pending invitation atomically');
select is((select status from legal_ops.invitations where invitation_token_hash = encode(extensions.digest('stale-revoked-token-0123456789', 'sha256'), 'hex')), 'revoked', 'revocation marks the pending invitation revoked');
set local request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
set local request.jwt.claim.email = 'client.test@example.invalid';
set local request.jwt.claims = '{"sub":"33333333-3333-3333-3333-333333333333","email":"client.test@example.invalid","role":"authenticated"}';
select throws_ok($$ select dashboard_api.accept_invitation('stale-revoked-token-0123456789') $$, '42501', 'invalid, expired, or consumed invitation', 'revoked membership cannot accept its stale invitation');
set local request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
set local request.jwt.claim.email = 'owner.test@example.invalid';
set local request.jwt.claims = '{"sub":"11111111-1111-1111-1111-111111111111","email":"owner.test@example.invalid","role":"authenticated"}';
select lives_ok($$ select dashboard_api.prepare_invitation('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'client.test@example.invalid', 'lawyer', 'reinvite-token-value-0123456789', now() + interval '1 day') $$, 'membership manager can re-invite after a revocation');
set local request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
set local request.jwt.claim.email = 'client.test@example.invalid';
set local request.jwt.claims = '{"sub":"33333333-3333-3333-3333-333333333333","email":"client.test@example.invalid","role":"authenticated"}';
select is((dashboard_api.accept_invitation('reinvite-token-value-0123456789')->>'organization_id')::uuid, 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'::uuid, 'a re-invitation after revocation activates the membership again');

reset role;
set local role service_role;
select lives_ok($$ select dashboard_api.record_server_agent_action('11111111-1111-1111-1111-111111111111', '50000000-0000-0000-0000-000000000005', 'test.server_action', 'succeeded', 'aaaaaaaa-0000-0000-0000-000000000002') $$, 'service role can write a validated server agent action');
select throws_ok($$ select dashboard_api.record_server_agent_action(p_actor_auth_user_id => '11111111-1111-1111-1111-111111111111', p_dashboard_session_id => '50000000-0000-0000-0000-000000000005', p_action_type => 'test.organization_action_spoof', p_status => 'succeeded') $$, '42501', 'dashboard session is not authorized for this server action', 'matter-scoped server session cannot be mislabeled organization-level');
select lives_ok($$ select dashboard_api.record_server_agent_action(p_actor_auth_user_id => '11111111-1111-1111-1111-111111111111', p_dashboard_session_id => '50000000-0000-0000-0000-000000000009', p_action_type => 'test.organization_action', p_status => 'succeeded') $$, 'service role can write an organization-level action through an organization-level session');
reset role;
set local role authenticated;
set local request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
select is((select count(*)::integer from legal_ops.agent_actions where action_type = 'test.server_action'), 1, 'service-only agent action is recorded with validated session provenance');
select is((select matter_id from legal_ops.agent_actions where action_type = 'test.organization_action'), null::uuid, 'organization-level service action records a null matter id');

select * from finish();
rollback;
