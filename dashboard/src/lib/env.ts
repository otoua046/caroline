export const env = {
  supabaseUrl: process.env.NEXT_PUBLIC_SUPABASE_URL,
  supabasePublishableKey: process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY,
  appUrl: process.env.NEXT_PUBLIC_APP_URL,
  hermesUrl: process.env.HERMES_API_URL ?? process.env.HERMES_API_BASE_URL,
  hermesKey: process.env.HERMES_API_KEY,
  healthSnapshotPath: process.env.CAROLINE_HEALTH_SNAPSHOT_PATH ?? process.env.HOST_HEALTH_FILE,
}

export function hasSupabaseConfig() {
  return Boolean(env.supabaseUrl && env.supabasePublishableKey)
}

export function isTestMode() {
  return process.env.NODE_ENV !== 'production' && process.env.NEXT_PUBLIC_TEST_MODE === '1'
}
