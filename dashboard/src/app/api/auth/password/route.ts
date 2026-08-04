import { NextRequest, NextResponse } from 'next/server'
import { z } from 'zod'
import { dashboardApi } from '@/lib/dashboard-api'
import { env, hasSupabaseConfig } from '@/lib/env'
import { hasActiveOrganization } from '@/lib/auth-callback-contract'
import { allowRateLimit, readBoundedForm, sameOrigin } from '@/lib/security'
import { createClient } from '@/lib/supabase/server'

const input = z.object({ email: z.string().trim().toLowerCase().email().max(254), password: z.string().min(1).max(128) })
const invalidCredentials = '/login?error=invalid_credentials'

export async function POST(request: NextRequest) {
  const redirectBase = env.appUrl ?? request.url
  if (!sameOrigin(request)) return NextResponse.redirect(new URL(invalidCredentials, redirectBase), { status: 303 })
  let form: URLSearchParams
  try { form = await readBoundedForm(request, 8_000) } catch { return NextResponse.redirect(new URL(invalidCredentials, redirectBase), { status: 303 }) }
  const parsed = input.safeParse({ email: form.get('email'), password: form.get('password') })
  if (!parsed.success || !hasSupabaseConfig() || !allowRateLimit(`password:${parsed.success ? parsed.data.email : 'invalid'}`)) return NextResponse.redirect(new URL(invalidCredentials, redirectBase), { status: 303 })
  const client = await createClient()
  if (!client) return NextResponse.redirect(new URL(invalidCredentials, redirectBase), { status: 303 })
  let result
  try { result = await client.auth.signInWithPassword(parsed.data) } catch { return NextResponse.redirect(new URL(invalidCredentials, redirectBase), { status: 303 }) }
  if (result.error || !result.data.session) return NextResponse.redirect(new URL(invalidCredentials, redirectBase), { status: 303 })
  try {
    if (!hasActiveOrganization(await dashboardApi.organizations())) {
      await client.auth.signOut()
      return NextResponse.redirect(new URL(invalidCredentials, redirectBase), { status: 303 })
    }
  } catch {
    await client.auth.signOut()
    return NextResponse.redirect(new URL(invalidCredentials, redirectBase), { status: 303 })
  }
  return NextResponse.redirect(new URL('/overview', redirectBase), { status: 303 })
}
