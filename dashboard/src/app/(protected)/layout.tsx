import { redirect } from 'next/navigation'
import { AppShell } from '@/components/app-shell'
import { dashboardApi } from '@/lib/dashboard-api'
import { getVerifiedUser } from '@/lib/supabase/server'

export const dynamic = 'force-dynamic'

export default async function ProtectedLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  const user = await getVerifiedUser()
  if (!user) redirect('/login?error=auth_required')
  const workspaces = await dashboardApi.organizations()
  const workspace = workspaces[0]
  return <AppShell email={workspace?.actor_email ?? user.email} displayName={workspace?.actor_display_name ?? undefined} workspaceName={workspace?.name} roleName={workspace?.role_name}>{children}</AppShell>
}
