import { NextRequest, NextResponse } from 'next/server'
import { createClient } from '@/lib/supabase/server'
import { env } from '@/lib/env'
import { dashboardApi } from '@/lib/dashboard-api'
import { hasActiveOrganization } from '@/lib/auth-callback-contract'

export async function GET(request: NextRequest) {
  const code = request.nextUrl.searchParams.get('code')
  const invitationToken = request.nextUrl.searchParams.get('invitation_token')
  const destination = new URL('/login?error=callback_failed', env.appUrl ?? request.url)
  if (!code) return NextResponse.redirect(destination)
  const client = await createClient()
  if (!client) return NextResponse.redirect(destination)
  const { error } = await client.auth.exchangeCodeForSession(code)
  if (error) return NextResponse.redirect(destination)
  if (invitationToken) {
    const membership = await dashboardApi.rpc('accept_invitation', { p_invitation_token: invitationToken })
    if (membership.error) { await client.auth.signOut(); return NextResponse.redirect(destination) }
  } else {
    try {
      if (!hasActiveOrganization(await dashboardApi.organizations())) { await client.auth.signOut(); return NextResponse.redirect(destination) }
    } catch { await client.auth.signOut(); return NextResponse.redirect(destination) }
  }
  return NextResponse.redirect(new URL('/overview', env.appUrl ?? request.url))
}
