import { ProfileForm } from '@/components/profile-form'
import { PageHeader, Panel } from '@/components/ui'
import { dashboardApi } from '@/lib/dashboard-api'

export default async function Page() {
  const workspaces = await dashboardApi.organizations()
  const current = workspaces[0]
  return <main className="content"><PageHeader title="Settings" detail="Manage your identity and workspace preferences." /><Panel title="Your profile"><ProfileForm initialName={current?.actor_display_name} email={current?.actor_email} /></Panel><section className="panel section-gap"><div className="panel-head"><div><h2>Workspace branding</h2><p>You are working in the {current?.name ?? 'authorized'} workspace.</p></div></div><div className="panel-body"><div className="workspace-brand-preview"><span className="avatar">{current?.name?.slice(0, 2).toUpperCase() ?? 'WS'}</span><div><strong>{current?.name ?? 'Authorized workspace'}</strong><p>Visible throughout Caroline so staff always know which firm context is active.</p></div></div></div></section></main>
}
