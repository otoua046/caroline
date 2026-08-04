import { NextRequest, NextResponse } from 'next/server'
import { z } from 'zod'
import { dashboardApi } from '@/lib/dashboard-api'
import { hasActiveOrganization } from '@/lib/auth-callback-contract'
import { readBoundedJson, sameOrigin } from '@/lib/security'
import { createClient, getVerifiedUser } from '@/lib/supabase/server'

const input = z.object({
  invitation_id: z.string().uuid().optional(),
  setup_password: z.boolean().optional(),
  recovery: z.boolean().optional(),
  code: z.string().min(1).max(2_048).optional(),
})

function failed(status: number) {
  return NextResponse.json({ error: 'The sign-in could not be completed.' }, { status })
}

export async function POST(request: NextRequest) {
  if (!sameOrigin(request)) return failed(403)
  let parsed: z.infer<typeof input>
  try { parsed = input.parse(await readBoundedJson(request, 8_000)) } catch { return failed(400) }
  const client = await createClient()
  if (!client) return failed(401)
  if (parsed.code) {
    try {
      const exchange = await client.auth.exchangeCodeForSession(parsed.code)
      if (exchange.error) return failed(401)
    } catch { return failed(401) }
  }
  const user = await getVerifiedUser()
  if (!user) return failed(401)
  if (parsed.invitation_id) {
    const membership = await dashboardApi.rpc('accept_invitation_by_id', { p_invitation_id: parsed.invitation_id })
    if (membership.error) { await client.auth.signOut(); return failed(403) }
  }
  try {
    if (!hasActiveOrganization(await dashboardApi.organizations())) { await client.auth.signOut(); return failed(403) }
  } catch { await client.auth.signOut(); return failed(503) }
  const destination = parsed.recovery
    ? '/auth/set-password?mode=recovery'
    : parsed.invitation_id && parsed.setup_password
      ? '/auth/set-password'
      : '/overview'
  return NextResponse.json({ destination }, { status: 200 })
}
