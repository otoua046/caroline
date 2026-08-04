import Link from 'next/link'
import { ChatPanel } from '@/components/chat-panel'
import { MatterWorkspaceTab } from '@/components/dashboard-pages'
import { MatterNoteForm } from '@/components/matter-forms'
import { dashboardApi } from '@/lib/dashboard-api'

const tabs = ['Overview', 'Parties', 'Documents', 'Tasks', 'Deadlines', 'Notes', 'Timeline', 'Caroline activity', 'Chat'] as const
export default async function Page({ params, searchParams }: { params: Promise<{ id: string }>; searchParams: Promise<{ tab?: string }> }) {
  const id = (await params).id; const active = tabs.includes((await searchParams).tab as typeof tabs[number]) ? (await searchParams).tab! : 'Overview'
  const chatData = active === 'Chat' ? await Promise.all([dashboardApi.organizations(), dashboardApi.matters(), dashboardApi.documents()]) : null
  const chat = chatData ? <ChatPanel matterId={id} organizations={chatData[0]} matters={chatData[1]} documents={chatData[2]} userName={chatData[0][0]?.actor_display_name ?? chatData[0][0]?.actor_email?.split('@')[0] ?? 'You'} /> : null
  return <main className={`content ${active === 'Chat' ? 'matter-chat-page' : ''}`}><div className="page-header"><div><h1>Matter workspace</h1><p>Authorized matter information and actions.</p></div></div><nav className="tabbar" aria-label="Matter workspace sections">{tabs.map((tab) => <Link className={`tab ${active === tab ? 'active' : ''}`} key={tab} href={`/matters/${id}?tab=${encodeURIComponent(tab)}`}>{tab}</Link>)}</nav>{active === 'Chat' ? chat : <><MatterWorkspaceTab id={id} tab={active} />{active === 'Notes' ? <section className="panel section-gap"><div className="panel-head"><h2>Add note</h2></div><div className="panel-body"><MatterNoteForm matterId={id} /></div></section> : null}</>}</main>
}
