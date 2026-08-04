import { NextRequest, NextResponse } from 'next/server'
import { chatInput } from '@/lib/schemas'
import { dashboardApi } from '@/lib/dashboard-api'
import { env } from '@/lib/env'
import { allowRateLimit, readBoundedJson, sameOrigin } from '@/lib/security'
import { getVerifiedUser } from '@/lib/supabase/server'
import { createAdminClient } from '@/lib/supabase/admin'
import type { Json } from '@/lib/supabase/database.types'
import { buildHermesPrompt, hasNoEnabledHermesToolsets, hermesConnectionOutcome, organizationSessionKey, type ChatAuthorization, type HermesToolsetsResponse } from '@/lib/hermes-contract'

async function recordServerAction(userId: string, sessionId: string, matterId: string | null, status: 'requested' | 'succeeded' | 'failed', idempotency: string, metadata: Json) {
  const admin = createAdminClient()
  if (!admin) return false
  const result = await admin.schema('dashboard_api').rpc('record_server_agent_action', { p_actor_auth_user_id: userId, p_dashboard_session_id: sessionId, p_matter_id: matterId ?? undefined, p_action_type: 'chat.request', p_status: status, p_result_metadata: metadata, p_idempotency_key: idempotency, p_origin: 'user_requested' })
  return !result.error
}

function toolsetsUrl(base: string) { return new URL('/v1/toolsets', base).toString() }
function chatUrl(base: string) { return new URL('/v1/chat/completions', base).toString() }

async function hermesIsConstrained() {
  if (!env.hermesUrl || !env.hermesKey) return false
  try {
    const response = await fetch(toolsetsUrl(env.hermesUrl), { headers: { Authorization: `Bearer ${env.hermesKey}` }, cache: 'no-store', signal: AbortSignal.timeout(3_000) })
    if (!response.ok) return false
    const body = await response.json() as HermesToolsetsResponse
    return hasNoEnabledHermesToolsets(body)
  } catch { return false }
}

export async function POST(request: NextRequest) {
  if (!sameOrigin(request)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 })
  const user = await getVerifiedUser()
  if (!user) return NextResponse.json({ error: 'Authentication is required.' }, { status: 401 })
  if (!allowRateLimit(user.id)) return NextResponse.json({ error: 'Too many requests. Please wait a moment.' }, { status: 429 })
  try {
    const input = chatInput.parse(await readBoundedJson(request, 16_000))
    const authorization = await dashboardApi.rpc('authorize_chat_context', { p_matter_id: input.matter_id ?? undefined, p_organization_id: input.organization_id ?? undefined, p_document_id: input.document_id ?? undefined })
    const context = authorization.data as ChatAuthorization | null
    if (authorization.error || !context?.organization_id) return NextResponse.json({ error: 'This matter is not available for chat.' }, { status: 403 })
    if (!await hermesIsConstrained()) return NextResponse.json({ error: 'Chat is unavailable because the private assistant surface is not ready.' }, { status: 503 })
    const stableContext = context.matter_id ? `dashboard:${user.id}:${context.matter_id}` : organizationSessionKey(user.id, context.organization_id)
    const idempotency = crypto.randomUUID()
    const mapped = await dashboardApi.rpc('map_dashboard_session', { p_client_session_id: stableContext, p_matter_id: context.matter_id ?? undefined, p_organization_id: context.organization_id })
    if (mapped.error || typeof mapped.data !== 'string') return NextResponse.json({ error: 'Chat is unavailable because secure audit attribution could not be established.' }, { status: 503 })
    const dashboardSessionId = mapped.data
    if (!await recordServerAction(user.id, dashboardSessionId, context.matter_id ?? null, 'requested', idempotency, { source: 'dashboard' })) return NextResponse.json({ error: 'Chat is unavailable because secure audit attribution could not be established.' }, { status: 503 })
    const prompt = buildHermesPrompt(context, input.message)
    let upstream: Response
    try {
      upstream = await fetch(chatUrl(env.hermesUrl!), {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${env.hermesKey}`, 'X-Hermes-Session-Id': stableContext, 'X-Hermes-Session-Key': stableContext },
        body: JSON.stringify({ model: 'hermes-agent', stream: true, messages: [{ role: 'user', content: prompt }] }),
        signal: AbortSignal.timeout(60_000),
      })
    } catch (error) {
      await recordServerAction(user.id, dashboardSessionId, context.matter_id ?? null, 'failed', idempotency, { source: 'hermes', outcome: hermesConnectionOutcome(error) })
      return NextResponse.json({ error: 'Caroline could not respond right now.' }, { status: 502 })
    }
    if (!upstream.ok || !upstream.body) { await recordServerAction(user.id, dashboardSessionId, context.matter_id ?? null, 'failed', idempotency, { source: 'hermes', outcome: 'upstream_failure' }); return NextResponse.json({ error: 'Caroline could not respond right now.' }, { status: 502 }) }
    const hermesSessionId = upstream.headers.get('x-hermes-session-id')
    const reader = upstream.body.getReader(); let completed = false
    const record = (status: 'succeeded' | 'failed', outcome: string) => recordServerAction(user.id, dashboardSessionId, context.matter_id ?? null, status, idempotency, { source: 'hermes', outcome, hermes_session_id: hermesSessionId ?? undefined })
    const audited = new ReadableStream({ async pull(controller) { try { const chunk = await reader.read(); if (chunk.done) { completed = true; await record('succeeded', 'stream_complete'); controller.close() } else controller.enqueue(chunk.value) } catch { await record('failed', 'stream_error'); controller.error(new Error('Upstream stream failed.')) } }, async cancel() { await reader.cancel(); if (!completed) await record('failed', 'stream_interrupted') } })
    return new NextResponse(audited, { status: 200, headers: { 'Content-Type': upstream.headers.get('content-type') ?? 'text/event-stream', 'Cache-Control': 'no-store', Connection: 'keep-alive' } })
  } catch (error) {
    const status = error instanceof Error && error.message === 'body_too_large' ? 413 : 400
    return NextResponse.json({ error: status === 413 ? 'Request is too large.' : 'Chat request failed.' }, { status })
  }
}
