import { NextRequest, NextResponse } from 'next/server'
import { z } from 'zod'
import { env, hasSupabaseConfig } from '@/lib/env'
import { allowRateLimit, readBoundedForm, sameOrigin } from '@/lib/security'
import { createEmailLinkClient } from '@/lib/supabase/admin'

const input = z.object({ email: z.string().trim().toLowerCase().email().max(254) })

function recoveryCallbackUrl(request: NextRequest) {
  const callback = new URL('/auth/callback', env.appUrl ?? request.url)
  callback.searchParams.set('type', 'recovery')
  return callback.toString()
}

export async function POST(request: NextRequest) {
  const redirectBase = env.appUrl ?? request.url
  if (!sameOrigin(request)) return NextResponse.redirect(new URL('/login?error=callback_failed', redirectBase), { status: 303 })
  let form: URLSearchParams
  try { form = await readBoundedForm(request, 8_000) } catch { return NextResponse.redirect(new URL('/auth/forgot-password?error=invalid_email', redirectBase), { status: 303 }) }
  const parsed = input.safeParse({ email: form.get('email') })
  if (!parsed.success) return NextResponse.redirect(new URL('/auth/forgot-password?error=invalid_email', redirectBase), { status: 303 })
  if (hasSupabaseConfig() && allowRateLimit(`password-reset:${parsed.data.email}`)) {
    const client = createEmailLinkClient()
    try { if (client) await client.auth.resetPasswordForEmail(parsed.data.email, { redirectTo: recoveryCallbackUrl(request) }) } catch { /* Keep recovery delivery opaque. */ }
  }
  return NextResponse.redirect(new URL('/login?sent=recovery', redirectBase), { status: 303 })
}
