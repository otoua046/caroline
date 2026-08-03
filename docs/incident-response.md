# Incident response

1. Preserve timestamps, sanitized health state, deployment release identifiers, and relevant access evidence; do not copy messages, documents, or secrets into an incident record.
2. Contain through the responsible operator: disable the affected dashboard path or runtime service if necessary, without changing SSH, firewall, DNS, or unrelated services.
3. Revoke/rotate impacted credentials at the issuing provider and examine authorized-access scope.
4. Restore only from a verified backup through the documented isolated restore test and an approved recovery plan.
5. Record root cause, affected data scope, notifications required by counsel/privacy leadership, and corrective controls.

No automated incident script makes production configuration, DNS, firewall, OAuth, or Telegram changes.
