import { createServerClient } from '@supabase/ssr'
import { NextRequest, NextResponse } from 'next/server'
import { env, hasSupabaseConfig } from '@/lib/env'

export async function proxy(request: NextRequest) {
  if (!hasSupabaseConfig()) return NextResponse.next()
  const response = NextResponse.next({ request })
  const client = createServerClient(env.supabaseUrl!, env.supabasePublishableKey!, { cookies: { getAll: () => request.cookies.getAll(), setAll: (items) => { items.forEach(({ name, value, options }) => response.cookies.set(name, value, options)) } } })
  await client.auth.getUser()
  return response
}

export const config = { matcher: ['/((?!_next/static|_next/image|favicon.ico|.*\\.(?:svg|png|jpg|jpeg|gif|webp)$).*)'] }
