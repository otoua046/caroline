import { redirect } from 'next/navigation'
import { AppShell } from '@/components/app-shell'
import { getVerifiedUser } from '@/lib/supabase/server'

export const dynamic = 'force-dynamic'

export default async function ProtectedLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  const user = await getVerifiedUser()
  if (!user) redirect('/login?error=auth_required')
  return <AppShell email={user.email}>{children}</AppShell>
}
