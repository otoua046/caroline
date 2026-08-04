-- Reference-only seed. It deliberately contains no auth users, staff, clients,
-- matters, consultations, documents, deadlines, credentials, or activity.
insert into legal_ops.organizations (slug, name)
values ('mandall-immigration', 'Mandall Immigration')
on conflict (slug) do update set name = excluded.name, updated_at = now();

insert into legal_ops.roles (slug, name, is_client_role) values
  ('owner-managing-lawyer', 'Owner / Managing Lawyer', false),
  ('lawyer', 'Lawyer', false),
  ('consultation-lawyer', 'Consultation Lawyer', false),
  ('backend-lawyer', 'Backend Lawyer', false),
  ('case-manager', 'Case Manager', false),
  ('appointment-setter-intake', 'Appointment Setter / Intake', false),
  ('administrator', 'Administrator', false),
  ('client-reserved', 'Client reserved', true)
on conflict (slug) do update set name = excluded.name, is_client_role = excluded.is_client_role;

insert into legal_ops.permissions (slug, description) values
  ('members.read', 'Read organization memberships'),
  ('members.manage', 'Invite, change, and revoke organization memberships'),
  ('access.manage', 'Grant and revoke client or matter access'),
  ('clients.create', 'Create clients'),
  ('clients.write', 'Update clients and contacts'),
  ('matters.create', 'Create matters'),
  ('matters.write', 'Update matters and matter metadata'),
  ('consultations.write', 'Create and update consultations'),
  ('tasks.write', 'Create and update tasks'),
  ('deadlines.write', 'Create and update deadlines'),
  ('notes.write', 'Create internal and shared notes'),
  ('work.write', 'Record work events'),
  ('documents.write', 'Register and update documents'),
  ('audit.read', 'Read organization audit events'),
  ('integrations.manage', 'Manage integration connection contracts')
on conflict (slug) do update set description = excluded.description;

-- The Owner is intentionally broad. Other staff roles are capability-limited;
-- none get data visibility from a role alone because RLS still requires an
-- explicit client or matter grant.
insert into legal_ops.role_permissions (role_id, permission_id)
select r.id, p.id
from legal_ops.roles r
join legal_ops.permissions p on (
  r.slug = 'owner-managing-lawyer'
  or (r.slug = 'lawyer' and p.slug in ('clients.create','clients.write','matters.create','matters.write','tasks.write','deadlines.write','notes.write','work.write','documents.write'))
  or (r.slug = 'consultation-lawyer' and p.slug in ('consultations.write','notes.write'))
  or (r.slug = 'backend-lawyer' and p.slug in ('matters.write','tasks.write','deadlines.write','notes.write','work.write','documents.write'))
  or (r.slug = 'case-manager' and p.slug in ('clients.write','tasks.write','deadlines.write','notes.write','documents.write'))
  or (r.slug = 'appointment-setter-intake' and p.slug in ('clients.create','consultations.write'))
  or (r.slug = 'administrator' and p.slug in ('members.read','members.manage','access.manage','clients.create','clients.write','audit.read','integrations.manage'))
)
where r.slug <> 'client-reserved'
on conflict do nothing;

insert into legal_ops.matter_types (organization_id, slug, name)
select o.id, v.slug, v.name
from legal_ops.organizations o
cross join (values
  ('consultation', 'Consultation'),
  ('temporary-residence', 'Temporary Residence'),
  ('permanent-residence', 'Permanent Residence'),
  ('citizenship', 'Citizenship'),
  ('appeal', 'Appeal')
) as v(slug, name)
where o.slug = 'mandall-immigration'
on conflict (organization_id, slug) do update set name = excluded.name, active = true;
