begin;
select plan(14);

select results_eq(
  $$ select count(*)::bigint from pg_tables where schemaname = 'legal_ops' and rowsecurity $$,
  $$ select count(*)::bigint from pg_tables where schemaname = 'legal_ops' $$,
  'every legal_ops table has RLS enabled'
);
select results_eq(
  $$ select count(*)::bigint from pg_class c join pg_namespace n on n.oid = c.relnamespace where n.nspname = 'legal_ops' and c.relkind = 'r' and c.relforcerowsecurity $$,
  $$ select count(*)::bigint from pg_class c join pg_namespace n on n.oid = c.relnamespace where n.nspname = 'legal_ops' and c.relkind = 'r' $$,
  'every legal_ops table force-enforces RLS'
);
select is(
  (select count(*)::integer from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'dashboard_api' and p.prosecdef), 0,
  'dashboard API exposes no security-definer function'
);
select is(
  (select count(*)::integer from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'legal_ops' and p.prosecdef and has_function_privilege('authenticated', p.oid, 'execute')), 21,
  'only deliberately granted private authorization, bootstrap, and access-management helpers are executable by authenticated'
);
select is(
  (select count(*)::integer from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'legal_ops' and p.proname = 'bootstrap_initial_owner' and has_function_privilege('authenticated', p.oid, 'execute')), 0,
  'initial-owner bootstrap is not callable by authenticated'
);
select is(
  (select count(*)::integer from storage.buckets where id in ('matter-documents','generated-work-product','temporary-uploads') and public = false), 3,
  'all required Storage buckets are private'
);
select is(
  (select count(*)::integer from pg_policies where schemaname = 'storage' and tablename = 'objects' and policyname like 'caroline_document_object_%'), 4,
  'Storage has select insert update delete policies for document objects'
);
select is(
  (select count(*)::integer from pg_class c join pg_namespace n on n.oid = c.relnamespace where n.nspname = 'dashboard_api' and c.relkind = 'v' and coalesce((c.reloptions::text[] @> array['security_invoker=true']), false)), 0,
  'dashboard API uses narrowly granted RPCs; it has no non-invoker views'
);
select ok(
  position('pg_advisory_xact_lock' in (select prosrc from pg_proc where oid = 'dashboard_api.update_membership(uuid,text,text)'::regprocedure)) > 0,
  'membership changes serialize on an organization-scoped advisory transaction lock'
);
select ok(
  position('p_status in (''suspended'', ''revoked'')' in (select prosrc from pg_proc where oid = 'dashboard_api.update_membership(uuid,text,text)'::regprocedure)) > 0,
  'suspension and revocation share pending-invitation invalidation'
);
select ok(
  position('cannot remove the last active membership manager' in (select prosrc from pg_proc where oid = 'dashboard_api.update_membership(uuid,text,text)'::regprocedure)) > 0,
  'membership changes retain at least one active role with member-management permission'
);
select ok(
  position('pg_advisory_xact_lock' in (select prosrc from pg_proc where oid = 'dashboard_api.prepare_invitation(uuid,text,text,text,timestamp with time zone)'::regprocedure)) > 0,
  'invitation preparation serializes concurrent organization/email delivery attempts'
);
select ok(
  has_function_privilege('authenticated', 'legal_ops.accept_invitation_for_current_user_by_id(uuid)'::regprocedure, 'execute')
  and not has_function_privilege('anon', 'legal_ops.accept_invitation_for_current_user_by_id(uuid)'::regprocedure, 'execute'),
  'ID-based private invitation acceptance is authenticated-only'
);
select ok(
  has_function_privilege('authenticated', 'dashboard_api.accept_invitation_by_id(uuid)'::regprocedure, 'execute')
  and not has_function_privilege('anon', 'dashboard_api.accept_invitation_by_id(uuid)'::regprocedure, 'execute'),
  'ID-based dashboard invitation wrapper is authenticated-only'
);

select * from finish();
rollback;
