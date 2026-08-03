# Data model

The initial Supabase foundation has no users or application data. Model future legal-operations records with explicit tenant/organization, matter, task, document metadata, source/provenance, status, owner, due-date, and audit fields. Store document blobs separately from metadata; metadata should reference controlled storage paths rather than embed sensitive content.

Every mutable record needs created/updated timestamps and actor attribution. Status fields are operational, not legal determinations. Jurisdictional/legal requirements are out of scope until a lawyer-approved specification exists.
