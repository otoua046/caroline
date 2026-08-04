# Supabase verification

Run `supabase db reset --local` then `supabase test db --local supabase/tests`.

The invariant test inventories RLS and force-RLS flags, API security-definer
exposure, bootstrap ACLs, Storage privacy/policies, and the deliberate absence
of non-invoker dashboard views. The authorization test exercises cross-org,
ungranted-staff, transaction-bound creator bootstrap grants, arbitrary-grant
and revoked-grant denial, initial-contact creation, internal-note,
document-object, access-manager catalog/mutation without ordinary record
visibility, unauthorized-chat, and actor-spoofing denials.

Project `vownlsxebcyjhfvxetgq` already has the foundation migration, reference
seed, and exposed-schema configuration. The release gate is to verify that
hosted migration history includes every committed forward migration in
`supabase/migrations/`. The Data API exposes `dashboard_api` alongside the standard `public` and
`graphql_public` schemas, never `legal_ops`. New-table auto-exposure is disabled
by the generated config, and migration SQL grants only the exact authenticated
privileges required by the RPCs/RLS layer.

After a real authenticated owner exists, a database operator may run, through a
non-Data-API SQL connection: `select legal_ops.bootstrap_initial_owner('<auth-user-uuid>', 'mandall-immigration');`.
It is intentionally not executable by anon or authenticated users; there is no
first-user-wins endpoint. Application Storage requests use the publishable key
plus a user JWT. Signed URL issuance must first call `dashboard_api.can_access_document`;
service-role/secret keys are exceptional administration only.

`register_document` returns a pending `{ id, storage_path, bucket }` manifest.
The client uploads to that exact private path, then calls
`finalize_document_upload(p_document_id)`, which verifies the object through
Storage RLS before recording the uploader, received timestamp, and initial
version. Pending registrations are safe to clean up with a future retention job.
Invitation creators submit a high-entropy token to `prepare_invitation`; only its
SHA-256 hash is persisted and only a newly prepared record is delivered. A failed
delivery is revoked through `mark_invitation_delivery_failed`. `accept_invitation`
derives the user and email from the Auth JWT and atomically links the actor/membership. Generate committed
TypeScript database types only after the checked-in migrations are applied to the target
project (or from a faithful local database); no hand-maintained types are used.
