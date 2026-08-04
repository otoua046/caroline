import { NextRequest, NextResponse } from 'next/server'
import { z } from 'zod'
import { env, hasSupabaseConfig } from '@/lib/env'
import { readBoundedForm, sameOrigin } from '@/lib/security'
import { createClient, getVerifiedUser } from '@/lib/supabase/server'

const input = z.object({
  password: z.string().min(12).max(128),
  password_confirmation: z.string().min(12).max(128),
  mode: z.enum(['recovery', 'invite']).optional(),
}).refine((data) => data.password === data.password_confirmation, { path: ['password_confirmation'] })

function setPasswordPath(mode: string | null, error?: string) {
  const query = new URLSearchParams()
  if (mode === 'recovery') query.set('mode', 'recovery')
  if (error) query.set('error', error)
  const search = query.toString()
  return `/auth/set-password${search ? `?${search}` : ''}`
}

export async function POST(request: NextRequest) {
  const redirectBase = env.appUrl ?? request.url
  if (!sameOrigin(request)) return NextResponse.redirect(new URL('/login?error=callback_failed', redirectBase), { status: 303 })
  let form: URLSearchParams
  try { form = await readBoundedForm(request, 8_000) } catch { return NextResponse.redirect(new URL('/login?error=auth_required', redirectBase), { status: 303 }) }
  const mode = form.get('mode')
  const parsed = input.safeParse({ password: form.get('password'), password_confirmation: form.get('password_confirmation'), mode })
  if (!await getVerifiedUser()) return NextResponse.redirect(new URL('/login?error=auth_required', redirectBase), { status: 303 })
  if (!parsed.success || !hasSupabaseConfig()) return NextResponse.redirect(new URL(setPasswordPath(mode, 'invalid_password'), redirectBase), { status: 303 })
  const client = await createClient()
  if (!client) return NextResponse.redirect(new URL(setPasswordPath(mode, 'invalid_password'), redirectBase), { status: 303 })
  let result
  try { result = await client.auth.updateUser({ password: parsed.data.password }) } catch { return NextResponse.redirect(new URL(setPasswordPath(mode, 'invalid_password'), redirectBase), { status: 303 }) }
  if (result.error) return NextResponse.redirect(new URL(setPasswordPath(mode, 'invalid_password'), redirectBase), { status: 303 })
  if (parsed.data.mode === 'recovery') {
    await client.auth.signOut()
    return NextResponse.redirect(new URL('/login?sent=password_updated', redirectBase), { status: 303 })
  }
  return NextResponse.redirect(new URL('/overview', redirectBase), { status: 303 })
}
