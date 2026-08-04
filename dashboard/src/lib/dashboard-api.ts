import { z } from 'zod'
import { createClient } from '@/lib/supabase/server'
import { isTestMode } from '@/lib/env'
import type { Database } from '@/lib/supabase/database.types'

export type Client = { id: string; name: string; status?: string }
export type Organization = { id: string; name: string; slug: string; role_slug: string; role_name: string; actor_id?: string; actor_display_name?: string | null; actor_email?: string; can_manage_members?: boolean }
export type MatterStaff = { actor_id: string; name: string; access_level: string }
export type Matter = { id: string; organization_id?: string; reference_number?: string; title: string; client_id?: string; client_name?: string; status?: string; matter_type_id?: string | null; matter_type_name?: string | null; assigned_staff?: MatterStaff[] }
export type Task = { id: string; title: string; status?: string; priority?: string | null; blocker?: string | null; due_at?: string | null; matter_id?: string; matter_title?: string | null; client_name?: string | null; assigned_actor_id?: string | null; assigned_to?: string | null }
export type Deadline = { id: string; title: string; due_at?: string | null; matter_name?: string | null }
export type DocumentVersion = { id: string; version_number: number; filename?: string | null; mime_type?: string | null; byte_size?: number | null; checksum?: string | null; created_at?: string }
export type DocumentRequirement = { id: string; name: string; document_type: string; required: boolean; status: string; due_at?: string | null; matter_id: string; document_id?: string | null; document_status?: string | null }
export type Document = { id: string; name: string; status: string; document_type?: string; confidentiality?: string; original_filename?: string | null; mime_type?: string | null; byte_size?: number | null; checksum?: string | null; received_at?: string | null; matter_id?: string; matter_title?: string; client_name?: string; document_requirement_id?: string | null; current_version?: { id: string; version_number: number; checksum?: string | null; created_at?: string } | null; version_history?: DocumentVersion[] }
export type TimelineEntry = { id: string; title: string; occurred_at?: string }
export type Activity = TimelineEntry & { action_type?: string; status?: string; actor_name?: string | null; matter_title?: string | null; client_session_id?: string | null; has_error?: boolean; origin?: string; tool_count?: number; tool_names?: string[] }
export type Consultation = { id: string; status: string; scheduled_for?: string | null; client_name: string; matter_title?: string | null; assigned_to?: string | null }
export type UserAccess = { membership_id: string; organization_id: string; organization_name: string; actor_id: string; display_name: string; email: string; membership_status: string; role: string; role_slug: string; is_current_user?: boolean; client_grants: Array<{ client_id: string; access_level: string }>; matter_grants: Array<{ matter_id: string; access_level: string }> }
export type AccessManagementClient = { id: string; name: string; organization_id: string }
export type AccessManagementMatter = { id: string; title: string; reference_number: string; client_id: string; client_name: string; organization_id: string }
export type AccessManagementCatalog = { clients: AccessManagementClient[]; matters: AccessManagementMatter[] }
export type Summary = { active_clients: number; open_matters: number; tasks_due: number; overdue_tasks: number; upcoming_deadlines: number; waiting_documents: number }

const summarySchema = z.object({ active_clients: z.number(), open_matters: z.number(), tasks_due: z.number(), overdue_tasks: z.number(), upcoming_deadlines: z.number(), waiting_documents: z.number() })
const listSchema = <T extends z.ZodType>(schema: T) => z.array(schema)
const clientSchema = z.object({ id: z.string(), name: z.string(), status: z.string().optional() })
const organizationSchema = z.object({ id: z.string(), name: z.string(), slug: z.string(), role_slug: z.string(), role_name: z.string(), actor_id: z.string().optional(), actor_display_name: z.string().nullable().optional(), actor_email: z.string().optional(), can_manage_members: z.boolean().optional() })
const matterStaffSchema = z.object({ actor_id: z.string(), name: z.string(), access_level: z.string() })
const matterSchema = z.object({ id: z.string(), organization_id: z.string().optional(), reference_number: z.string().optional(), title: z.string(), client_id: z.string().optional(), client_name: z.string().optional(), status: z.string().optional(), matter_type_id: z.string().nullable().optional(), matter_type_name: z.string().nullable().optional(), assigned_staff: z.array(matterStaffSchema).optional() })
const taskSchema = z.object({ id: z.string(), title: z.string(), status: z.string().optional(), priority: z.string().nullable().optional(), blocker: z.string().nullable().optional(), due_at: z.string().nullable().optional(), matter_id: z.string().optional(), matter_title: z.string().nullable().optional(), client_name: z.string().nullable().optional(), assigned_actor_id: z.string().nullable().optional(), assigned_to: z.string().nullable().optional() })
const deadlineSchema = z.object({ id: z.string(), title: z.string(), due_at: z.string().nullable().optional(), matter_name: z.string().nullable().optional() })
const documentVersionSchema = z.object({ id: z.string(), version_number: z.number(), filename: z.string().nullable().optional(), mime_type: z.string().nullable().optional(), byte_size: z.number().nullable().optional(), checksum: z.string().nullable().optional(), created_at: z.string().optional() })
const documentSchema = z.object({ id: z.string(), name: z.string(), status: z.string(), document_type: z.string().optional(), confidentiality: z.string().optional(), original_filename: z.string().nullable().optional(), mime_type: z.string().nullable().optional(), byte_size: z.number().nullable().optional(), checksum: z.string().nullable().optional(), received_at: z.string().nullable().optional(), matter_id: z.string().optional(), matter_title: z.string().optional(), client_name: z.string().optional(), document_requirement_id: z.string().nullable().optional(), current_version: z.object({ id: z.string(), version_number: z.number(), checksum: z.string().nullable().optional(), created_at: z.string().optional() }).nullable().optional(), version_history: z.array(documentVersionSchema).optional() })
const documentRequirementSchema = z.object({ id: z.string(), name: z.string(), document_type: z.string(), required: z.boolean(), status: z.string(), due_at: z.string().nullable().optional(), matter_id: z.string(), document_id: z.string().nullable().optional(), document_status: z.string().nullable().optional() })
const deletedDocumentSchema = documentSchema.extend({ status: z.string().optional().default('removed'), deleted_at: z.string().nullable().optional() })
const activitySchema = z.object({ id: z.string(), title: z.string(), occurred_at: z.string().optional(), action_type: z.string().optional(), status: z.string().optional(), actor_name: z.string().nullable().optional(), matter_title: z.string().nullable().optional(), client_session_id: z.string().nullable().optional(), has_error: z.boolean().optional(), origin: z.string().optional(), tool_count: z.number().optional(), tool_names: z.array(z.string()).optional() })
const consultationSchema = z.object({ id: z.string(), status: z.string(), scheduled_for: z.string().nullable().optional(), client_name: z.string(), matter_title: z.string().nullable().optional(), assigned_to: z.string().nullable().optional() })
const userAccessSchema = z.object({ membership_id: z.string(), organization_id: z.string(), organization_name: z.string(), actor_id: z.string(), display_name: z.string(), email: z.string(), membership_status: z.string(), role: z.string(), role_slug: z.string(), is_current_user: z.boolean().optional(), client_grants: z.array(z.object({ client_id: z.string(), access_level: z.string() })), matter_grants: z.array(z.object({ matter_id: z.string(), access_level: z.string() })) })
const accessManagementCatalogSchema = z.object({ clients: z.array(z.object({ id: z.string(), name: z.string(), organization_id: z.string() })), matters: z.array(z.object({ id: z.string(), title: z.string(), reference_number: z.string(), client_id: z.string(), client_name: z.string(), organization_id: z.string() })) })
const workspaceRowSchema = z.object({ id: z.string(), title: z.string().optional(), name: z.string().optional(), status: z.string().optional(), due_at: z.string().nullable().optional(), occurred_at: z.string().nullable().optional(), party_role: z.string().optional(), assigned_to: z.string().nullable().optional(), blocker: z.string().nullable().optional(), visibility: z.string().optional(), body: z.string().optional(), current_version: z.object({ version_number: z.number().optional() }).nullable().optional(), client_name: z.string().optional(), reference_number: z.string().optional() }).passthrough()
const clientWorkspaceSchema = z.object({
  client: z.object({ id: z.string(), name: z.string(), status: z.string().optional() }).nullable(),
  matters: z.array(workspaceRowSchema).default([]),
  tasks: z.array(workspaceRowSchema).default([]),
  readiness: z.array(workspaceRowSchema).default([]),
  activity: z.array(workspaceRowSchema).default([]),
  assigned_staff: z.array(z.object({ matter_id: z.string(), staff: z.array(matterStaffSchema) })).default([]),
}).passthrough()
const matterWorkspaceSchema = z.object({
  matter: workspaceRowSchema.nullable(),
  parties: z.array(workspaceRowSchema).default([]),
  tasks: z.array(workspaceRowSchema).default([]),
  deadlines: z.array(workspaceRowSchema).default([]),
  notes: z.array(workspaceRowSchema).default([]),
  timeline: z.array(workspaceRowSchema).default([]),
  caroline_actions: z.array(workspaceRowSchema).default([]),
  documents: z.array(workspaceRowSchema).default([]),
}).passthrough()

export class DashboardUnavailableError extends Error { constructor() { super('Authorized dashboard data is unavailable.') } }

type DashboardFunctions = Database['dashboard_api']['Functions']
type DashboardFunctionName = keyof DashboardFunctions
type RpcArgs<Name extends DashboardFunctionName> = DashboardFunctions[Name]['Args']
type RpcResult<Name extends DashboardFunctionName> = DashboardFunctions[Name]['Returns']

async function rpc<Name extends DashboardFunctionName>(name: Name, args?: RpcArgs<Name>) {
  const client = await createClient()
  if (!client) return { data: null, error: new Error('Supabase is not configured.') }
  const result = await client.schema('dashboard_api').rpc(name, args as never)
  return { data: result.data as RpcResult<Name> | null, error: result.error }
}

async function list<T, Name extends DashboardFunctionName>(name: Name, schema: z.ZodType<T>, args?: RpcArgs<Name>): Promise<T[]> {
  if (isTestMode()) return []
  const result = await rpc(name, args)
  if (result.error) throw new DashboardUnavailableError()
  try { return listSchema(schema).parse(result.data) } catch { throw new DashboardUnavailableError() }
}

async function workspace<T, Name extends DashboardFunctionName>(name: Name, schema: z.ZodType<T>, args: RpcArgs<Name>): Promise<{ data: T | null; error: Error | null }> {
  if (isTestMode()) return { data: null, error: null }
  const result = await rpc(name, args)
  if (result.error || result.data === null) return { data: null, error: result.error }
  const parsed = schema.safeParse(result.data)
  return parsed.success ? { data: parsed.data, error: null } : { data: null, error: new DashboardUnavailableError() }
}

export const dashboardApi = {
  async summary(): Promise<Summary> { if (isTestMode()) return { active_clients: 0, open_matters: 0, tasks_due: 0, overdue_tasks: 0, upcoming_deadlines: 0, waiting_documents: 0 }; const r = await rpc('get_dashboard_summary'); if (r.error) throw new DashboardUnavailableError(); try { return summarySchema.parse(r.data) } catch { throw new DashboardUnavailableError() } },
  clients: () => list('get_user_clients', clientSchema),
  organizations: async (): Promise<Organization[]> => isTestMode() ? [{ id: '11111111-1111-4111-8111-111111111111', name: 'Mandall Immigration', slug: 'mandall-immigration', role_slug: 'owner-managing-lawyer', role_name: 'Owner / Managing Lawyer', actor_id: '22222222-2222-4222-8222-222222222222', actor_display_name: 'Oussama Touahri', actor_email: 'oussama@example.test', can_manage_members: true }] : list('get_user_organizations', organizationSchema),
  matters: async (): Promise<Matter[]> => isTestMode() ? [{ id: '33333333-3333-4333-8333-333333333333', organization_id: '11111111-1111-4111-8111-111111111111', reference_number: 'MND-2026-0042', title: 'Express Entry — Ahmed Family', client_id: '44444444-4444-4444-8444-444444444444', client_name: 'Ahmed Family', status: 'active', assigned_staff: [] }] : list('get_user_matters', matterSchema),
  tasks: () => list('get_open_tasks', taskSchema),
  deadlines: () => list('get_upcoming_deadlines', deadlineSchema),
  documentReadiness: (matterId?: string) => list('get_document_readiness', documentRequirementSchema, matterId ? { p_matter_id: matterId } : undefined),
  documents: async (): Promise<Document[]> => isTestMode() ? [{ id: '55555555-5555-4555-8555-555555555555', name: 'Passport — Ahmed', original_filename: 'Passport — Ahmed.pdf', document_type: 'passport', status: 'uploaded', matter_id: '33333333-3333-4333-8333-333333333333', matter_title: 'Express Entry — Ahmed Family', client_name: 'Ahmed Family' }] : list('get_user_documents', documentSchema),
  deletedDocuments: () => list('get_deleted_documents', deletedDocumentSchema),
  consultations: () => list('get_user_consultations', consultationSchema),
  usersAndAccess: async (): Promise<UserAccess[]> => isTestMode() ? [{ membership_id: '66666666-6666-4666-8666-666666666666', organization_id: '11111111-1111-4111-8111-111111111111', organization_name: 'Mandall Immigration', actor_id: '22222222-2222-4222-8222-222222222222', display_name: 'Oussama Touahri', email: 'oussama@example.test', membership_status: 'active', role: 'Owner / Managing Lawyer', role_slug: 'owner-managing-lawyer', is_current_user: true, client_grants: [], matter_grants: [] }] : list('get_users_and_access', userAccessSchema),
  async accessManagementCatalog(): Promise<AccessManagementCatalog> { if (isTestMode()) return { clients: [], matters: [] }; const result = await rpc('get_access_management_catalog'); if (result.error) { if ('code' in result.error && result.error.code === '42501') return { clients: [], matters: [] }; throw new DashboardUnavailableError() } try { return accessManagementCatalogSchema.parse(result.data) } catch { throw new DashboardUnavailableError() } },
  activity: () => list('get_recent_caroline_actions', activitySchema) as Promise<Activity[]>,
  timeline: (matterId: string) => list('get_audit_timeline', activitySchema, { p_matter_id: matterId }),
  clientWorkspace: (clientId: string) => workspace('get_client_workspace', clientWorkspaceSchema, { p_client_id: clientId }),
  matterWorkspace: (matterId: string) => workspace('get_matter_workspace', matterWorkspaceSchema, { p_matter_id: matterId }),
  rpc,
}
