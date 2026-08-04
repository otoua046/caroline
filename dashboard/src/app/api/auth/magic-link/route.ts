import { NextRequest, NextResponse } from 'next/server'
import { z } from 'zod'
import { env, hasSupabaseConfig } from '@/lib/env'
import { sameOrigin } from '@/lib/security'
import { createClient } from '@/lib/supabase/server'

const input = z.object({ email: z.string().email().max(254) })
export async function POST(request: NextRequest) {
  const redirectBase = env.appUrl ?? request.url
  if (!sameOrigin(request)) return NextResponse.redirect(new URL('/login?error=callback_failed', redirectBase))
  const form = await request.formData(); const parsed = input.safeParse({ email: form.get('email') })
  if (!parsed.success || !hasSupabaseConfig()) return NextResponse.redirect(new URL('/login?error=callback_failed', redirectBase))
  const client = await createClient(); if (!client) return NextResponse.redirect(new URL('/login?error=callback_failed', redirectBase))
  const result = await client.auth.signInWithOtp({ email: parsed.data.email, options: { shouldCreateUser: false, emailRedirectTo: new URL('/auth/callback', env.appUrl ?? request.url).toString() } })
  if (result.error) console.warn('Magic-link request was not delivered by Supabase Auth.', { code: result.error.code })
  return NextResponse.redirect(new URL('/login?sent=1', redirectBase))
}
