# RBAC

Use Supabase Auth identities, RLS, and server-side authorization together. Suggested future roles are administrator, legal professional, legal-operations staff, and read-only reviewer, but no role grants access outside its assigned organization and matters. Enforce organization/matter membership in every table policy and storage policy; never depend only on dashboard filtering.

Ordinary dashboard data access uses user-JWT Supabase SSR/RLS and does not use a secret key. `SUPABASE_SECRET_KEY` is the single approved exception: it is server-only, used only by the audited Users & Access invitation route for `auth.admin.inviteUserByEmail`, and never used for ordinary data reads/writes, chat, or browser code. It bypasses RLS, so any broader use requires a separate approved design review. Chat requests use the end user’s authorized context and must not become a route to privileged runtime tools.
