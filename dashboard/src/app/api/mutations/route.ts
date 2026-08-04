import { NextRequest, NextResponse } from 'next/server'
import { z } from 'zod'
import { dashboardApi } from '@/lib/dashboard-api'
import { readBoundedJson, sameOrigin } from '@/lib/security'
import { getVerifiedUser } from '@/lib/supabase/server'
import { accessInput, clientInput, deadlineInput, documentInput, finalizeDocumentInput, matterInput, membershipInput, noteInput, profileInput, statusInput, taskInput } from '@/lib/schemas'

const requestSchema = z.object({
  action: z.enum(['create_client', 'create_matter', 'create_task', 'update_task_status', 'create_deadline', 'register_document', 'finalize_document_upload', 'soft_delete_document', 'restore_document', 'create_note', 'update_membership', 'update_profile', 'set_client_access', 'revoke_client_access', 'set_matter_access', 'revoke_matter_access']),
  payload: z.unknown(),
})
export async function POST(request: NextRequest) {
  if (!sameOrigin(request)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 })
  const user = await getVerifiedUser()
  if (!user) return NextResponse.json({ error: 'Authentication is required.' }, { status: 401 })
  try {
    const body = requestSchema.parse(await readBoundedJson(request, 16_000))
    let result: Awaited<ReturnType<typeof dashboardApi.rpc>>
    switch (body.action) {
      case 'create_client': { const payload = clientInput.parse(body.payload); result = await dashboardApi.rpc('create_client', { p_organization_id: payload.organization_id, p_display_name: payload.name, p_primary_email: payload.email || undefined }); break }
      case 'create_matter': { const payload = matterInput.parse(body.payload); result = await dashboardApi.rpc('create_matter', { p_client_id: payload.client_id, p_reference_number: payload.reference_number, p_title: payload.title }); break }
      case 'create_task': { const payload = taskInput.parse(body.payload); result = await dashboardApi.rpc('create_task', { p_matter_id: payload.matter_id, p_title: payload.title, p_due_at: payload.due_at, p_assigned_actor_id: payload.assigned_actor_id ?? undefined, p_blocker: payload.blocker || undefined, p_priority: payload.priority }); break }
      case 'update_task_status': { const payload = statusInput.parse(body.payload); result = await dashboardApi.rpc('update_task_status', { p_task_id: payload.task_id, p_status: payload.status, p_blocker: payload.blocker || undefined }); break }
      case 'create_deadline': { const payload = deadlineInput.parse(body.payload); result = await dashboardApi.rpc('create_deadline', { p_matter_id: payload.matter_id, p_title: payload.title, p_due_at: payload.due_at }); break }
      case 'register_document': { const payload = documentInput.parse(body.payload); result = await dashboardApi.rpc('register_document', { p_matter_id: payload.matter_id, p_document_type: payload.document_type, p_title: payload.title, p_bucket: 'matter-documents', p_filename: payload.name, p_mime_type: payload.mime_type, p_byte_size: payload.size, p_checksum: payload.checksum, p_confidentiality: payload.confidentiality, p_requirement_id: payload.requirement_id ?? undefined }); break }
      case 'finalize_document_upload': { const payload = finalizeDocumentInput.parse(body.payload); result = await dashboardApi.rpc('finalize_document_upload', { p_document_id: payload.document_id }); break }
      case 'soft_delete_document': { const payload = finalizeDocumentInput.parse(body.payload); result = await dashboardApi.rpc('soft_delete_document', { p_document_id: payload.document_id }); break }
      case 'restore_document': { const payload = finalizeDocumentInput.parse(body.payload); result = await dashboardApi.rpc('restore_document', { p_document_id: payload.document_id }); break }
      case 'create_note': { const payload = noteInput.parse(body.payload); result = await dashboardApi.rpc('create_note', { p_matter_id: payload.matter_id, p_body: payload.body }); break }
      case 'update_membership': { const payload = membershipInput.parse(body.payload); result = await dashboardApi.rpc('update_membership', { p_membership_id: payload.membership_id, p_role_slug: payload.role_slug, p_status: payload.status }); break }
      case 'update_profile': { const payload = profileInput.parse(body.payload); result = await dashboardApi.rpc('update_current_actor_profile', { p_display_name: payload.display_name }); break }
      case 'set_client_access': { const payload = accessInput.parse(body.payload); if (!payload.access_level) return NextResponse.json({ error: 'An access level is required.' }, { status: 400 }); result = await dashboardApi.rpc('set_client_access', { p_client_id: payload.target_id, p_actor_id: payload.actor_id, p_access_level: payload.access_level }); break }
      case 'revoke_client_access': { const payload = accessInput.parse(body.payload); result = await dashboardApi.rpc('revoke_client_access', { p_client_id: payload.target_id, p_actor_id: payload.actor_id }); break }
      case 'set_matter_access': { const payload = accessInput.parse(body.payload); if (!payload.access_level) return NextResponse.json({ error: 'An access level is required.' }, { status: 400 }); result = await dashboardApi.rpc('set_matter_access', { p_matter_id: payload.target_id, p_actor_id: payload.actor_id, p_access_level: payload.access_level }); break }
      case 'revoke_matter_access': { const payload = accessInput.parse(body.payload); result = await dashboardApi.rpc('revoke_matter_access', { p_matter_id: payload.target_id, p_actor_id: payload.actor_id }); break }
    }
    if (result.error) {
      const message = 'message' in result.error ? result.error.message : ''
      if (body.action === 'update_membership' && (message.includes('last active owner') || message.includes('last active membership manager'))) return NextResponse.json({ error: 'Keep at least one active Owner or Administrator in the workspace.' }, { status: 409 })
      if (body.action === 'update_membership' && message.includes('your own membership')) return NextResponse.json({ error: 'You cannot suspend or revoke your own membership.' }, { status: 409 })
      return NextResponse.json({ error: 'The request could not be completed.' }, { status: 400 })
    }
    return NextResponse.json({ data: result.data })
  } catch {
    return NextResponse.json({ error: 'The request could not be completed.' }, { status: 400 })
  }
}
