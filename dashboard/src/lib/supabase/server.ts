import { createServerClient } from '@supabase/ssr'
import { cookies } from 'next/headers'
import { hasSupabaseConfig, isTestMode, env } from '@/lib/env'
import type { Database } from '@/lib/supabase/database.types'

export type VerifiedUser = { id: string; email?: string }

export async function createClient() {
  if (!hasSupabaseConfig()) return null
  const store = await cookies()
  return createServerClient<Database>(env.supabaseUrl!, env.supabasePublishableKey!, {
    cookies: {
      getAll: () => store.getAll(),
      setAll: (items) => {
        try { items.forEach(({ name, value, options }) => store.set(name, value, options)) } catch { /* RSC cannot set cookies */ }
      },
    },
  })
}

export async function getVerifiedUser(): Promise<VerifiedUser | null> {
  if (isTestMode()) return (await cookies()).get('caroline_test_user')?.value === '1' ? { id: 'test-user', email: 'test@example.invalid' } : null
  const client = await createClient()
  if (!client) return null
  const { data, error } = await client.auth.getUser()
  if (error || !data.user) return null
  return { id: data.user.id, email: data.user.email }
}
