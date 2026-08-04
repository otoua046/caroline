import { z } from 'zod'

export const clientInput = z.object({ organization_id: z.string().uuid(), name: z.string().trim().min(1).max(160), email: z.string().email().max(254).optional().or(z.literal('')) })
export const matterInput = z.object({ client_id: z.string().uuid(), reference_number: z.string().trim().min(1).max(100), title: z.string().trim().min(1).max(200) })
export const taskInput = z.object({ matter_id: z.string().uuid(), title: z.string().trim().min(1).max(240), due_at: z.string().datetime().optional(), assigned_actor_id: z.string().uuid().nullable().optional(), blocker: z.string().trim().max(2_000).optional(), priority: z.enum(['low', 'normal', 'high', 'urgent']).default('normal') })
export const deadlineInput = z.object({ matter_id: z.string().uuid(), title: z.string().trim().min(1).max(240), due_at: z.string().datetime() })
export const noteInput = z.object({ matter_id: z.string().uuid(), body: z.string().trim().min(1).max(10_000) })
export const documentInput = z.object({ matter_id: z.string().uuid(), name: z.string().trim().min(1).max(255), title: z.string().trim().min(1).max(255), document_type: z.string().trim().regex(/^[a-z0-9][a-z0-9_-]{1,62}$/), confidentiality: z.enum(['restricted', 'confidential', 'client_shared']), mime_type: z.enum(['application/pdf', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', 'image/jpeg', 'image/png']), size: z.number().int().positive().max(25 * 1024 * 1024), checksum: z.string().regex(/^[a-f0-9]{64}$/i), requirement_id: z.string().uuid().nullable().optional() })
export const finalizeDocumentInput = z.object({ document_id: z.string().uuid() })
export const statusInput = z.object({ task_id: z.string().uuid(), status: z.enum(['open', 'in_progress', 'blocked', 'completed']), blocker: z.string().trim().max(2_000).optional() })
export const membershipInput = z.object({ membership_id: z.string().uuid(), role_slug: z.enum(['owner-managing-lawyer', 'lawyer', 'consultation-lawyer', 'backend-lawyer', 'case-manager', 'appointment-setter-intake', 'administrator']), status: z.enum(['active', 'suspended', 'revoked']) })
export const profileInput = z.object({ display_name: z.string().trim().min(2).max(120) })
export const accessInput = z.object({ target_id: z.string().uuid(), actor_id: z.string().uuid(), access_level: z.enum(['read', 'write', 'manage']).optional(), revoke: z.boolean().optional() })
export const chatInput = z.object({ message: z.string().trim().min(1).max(8_000), matter_id: z.string().uuid().nullable().optional(), organization_id: z.string().uuid().nullable().optional(), document_id: z.string().uuid().nullable().optional() }).strict()
