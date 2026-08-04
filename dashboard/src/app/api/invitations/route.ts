import { NextRequest, NextResponse } from 'next/server'
import { z } from 'zod'
import { dashboardApi } from '@/lib/dashboard-api'
import { env } from '@/lib/env'
import { createAdminClient } from '@/lib/supabase/admin'
import { readBoundedJson, sameOrigin } from '@/lib/security'
import { allowRateLimit } from '@/lib/security'
import { getVerifiedUser } from '@/lib/supabase/server'

const input = z.object({ organization_id: z.string().uuid(), email: z.string().email().max(254), role_slug: z.string().regex(/^[a-z0-9_-]+$/) })
export async function POST(request: NextRequest) {
  if (!sameOrigin(request)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 })
  const user = await getVerifiedUser(); if (!user) return NextResponse.json({ error: 'Authentication is required.' }, { status: 401 }); if (!allowRateLimit(`invite:${user.id}`)) return NextResponse.json({ error: 'Too many invitation requests.' }, { status: 429 })
  const admin = createAdminClient()
  if (!admin) return NextResponse.json({ error: 'Invitations are not configured.' }, { status: 503 })
  try {
    const body = input.parse(await readBoundedJson(request, 8_000)); const users = await dashboardApi.usersAndAccess()
    if (!users.some((user) => user.organization_id === body.organization_id)) return NextResponse.json({ error: 'This organization is not available for invitations.' }, { status: 403 })
    const token = crypto.randomUUID() + crypto.randomUUID(); const expires = new Date(Date.now() + 7 * 24 * 60 * 60_000).toISOString()
    const created = await dashboardApi.rpc('create_invitation', { p_organization_id: body.organization_id, p_email: body.email, p_role_slug: body.role_slug, p_invitation_token: token, p_expires_at: expires })
    if (created.error) return NextResponse.json({ error: 'The invitation record could not be created.' }, { status: 400 })
    const callback = new URL('/auth/callback', env.appUrl ?? request.url); callback.searchParams.set('invitation_token', token)
    const invited = await admin.auth.admin.inviteUserByEmail(body.email, { redirectTo: callback.toString() })
    if (invited.error) return NextResponse.json({ error: 'The invitation email could not be sent. The pending record expires automatically.' }, { status: 502 })
    return NextResponse.json({ data: { sent: true } })
  } catch { return NextResponse.json({ error: 'The invitation could not be created.' }, { status: 400 }) }
}
