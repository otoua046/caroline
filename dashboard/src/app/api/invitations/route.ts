import { NextRequest, NextResponse } from 'next/server'
import { z } from 'zod'
import { dashboardApi } from '@/lib/dashboard-api'
import { env } from '@/lib/env'
import { createAdminClient, createInvitationOtpClient } from '@/lib/supabase/admin'
import { deliverInvitationEmail, invitationAcceptedResponse, revokeUndeliveredInvitation } from '@/lib/invitation-delivery'
import { readBoundedJson, sameOrigin } from '@/lib/security'
import { allowRateLimit } from '@/lib/security'
import { getVerifiedUser } from '@/lib/supabase/server'

const input = z.object({ organization_id: z.string().uuid(), email: z.string().email().max(254), role_slug: z.string().regex(/^[a-z0-9_-]+$/) })
const preparedInvitation = z.object({ invitation_id: z.string().uuid(), should_send: z.boolean() })
export async function POST(request: NextRequest) {
  if (!sameOrigin(request)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 })
  const user = await getVerifiedUser(); if (!user) return NextResponse.json({ error: 'Authentication is required.' }, { status: 401 }); if (!allowRateLimit(`invite:${user.id}`)) return NextResponse.json({ error: 'Too many invitation requests.' }, { status: 429 })
  try {
    const body = input.parse(await readBoundedJson(request, 8_000)); const users = await dashboardApi.usersAndAccess()
    if (!users.some((user) => user.organization_id === body.organization_id)) return NextResponse.json({ error: 'This organization is not available for invitations.' }, { status: 403 })
    const token = crypto.randomUUID() + crypto.randomUUID(); const expires = new Date(Date.now() + 7 * 24 * 60 * 60_000).toISOString()
    const prepared = await dashboardApi.rpc('prepare_invitation', { p_organization_id: body.organization_id, p_email: body.email, p_role_slug: body.role_slug, p_invitation_token: token, p_expires_at: expires })
    if (prepared.error) return NextResponse.json({ error: 'The invitation record could not be created.' }, { status: 400 })
    const invitation = preparedInvitation.safeParse(prepared.data)
    if (!invitation.success) return NextResponse.json({ error: 'The invitation record could not be created.' }, { status: 400 })
    if (!invitation.data.should_send) return NextResponse.json(invitationAcceptedResponse())
    const callback = new URL('/auth/callback', env.appUrl ?? request.url); callback.searchParams.set('invitation_id', invitation.data.invitation_id)
    const setupPasswordCallback = new URL(callback); setupPasswordCallback.searchParams.set('setup_password', '1')
    const admin = createAdminClient()
    if (!admin || !await deliverInvitationEmail(admin, createInvitationOtpClient, body.email, { newUser: setupPasswordCallback.toString(), existingUser: callback.toString() })) {
      const cleanedUp = await revokeUndeliveredInvitation(() => dashboardApi.rpc('mark_invitation_delivery_failed', { p_invitation_id: invitation.data.invitation_id }))
      if (!cleanedUp) return NextResponse.json({ error: 'The invitation email could not be sent. The pending record expires automatically.' }, { status: 502 })
      return NextResponse.json({ error: 'The invitation email could not be sent. The pending record expires automatically.' }, { status: 502 })
    }
    return NextResponse.json(invitationAcceptedResponse())
  } catch { return NextResponse.json({ error: 'The invitation could not be created.' }, { status: 400 }) }
}
