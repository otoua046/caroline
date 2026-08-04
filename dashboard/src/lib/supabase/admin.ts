import 'server-only'

import { createClient } from '@supabase/supabase-js'
import { env } from '@/lib/env'
import type { Database } from '@/lib/supabase/database.types'

/**
 * Returns the privileged client only inside server routes. This key bypasses RLS,
 * so browser code must use the authenticated SSR/browser clients instead.
 */
export function createAdminClient() {
  if (!process.env.SUPABASE_SECRET_KEY || !env.supabaseUrl) return null
  return createClient<Database>(env.supabaseUrl, process.env.SUPABASE_SECRET_KEY, {
    auth: { autoRefreshToken: false, persistSession: false, detectSessionInUrl: false },
  })
}

/** A non-persistent implicit-flow client for all server-triggered email links. */
export function createEmailLinkClient() {
  if (!env.supabaseUrl || !env.supabasePublishableKey) return null
  return createClient<Database>(env.supabaseUrl, env.supabasePublishableKey, {
    auth: { autoRefreshToken: false, persistSession: false, detectSessionInUrl: false, flowType: 'implicit' },
  })
}

/** @deprecated Compatibility alias for invitation delivery callers. */
export const createInvitationOtpClient = createEmailLinkClient
