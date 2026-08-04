import Link from 'next/link'
import { ChatPanel } from '@/components/chat-panel'
import { MatterWorkspaceTab } from '@/components/dashboard-pages'
import { MatterNoteForm } from '@/components/matter-forms'

const tabs = ['Overview', 'Parties', 'Documents', 'Tasks', 'Deadlines', 'Notes', 'Timeline', 'Caroline activity', 'Chat'] as const
export default async function Page({ params, searchParams }: { params: Promise<{ id: string }>; searchParams: Promise<{ tab?: string }> }) {
  const id = (await params).id; const active = tabs.includes((await searchParams).tab as typeof tabs[number]) ? (await searchParams).tab! : 'Overview'
  return <main className="content"><div className="page-header"><div><h1>Matter workspace</h1><p>Authorized matter information and actions.</p></div></div><nav className="tabbar" aria-label="Matter workspace sections">{tabs.map((tab) => <Link className={`tab ${active === tab ? 'active' : ''}`} key={tab} href={`/matters/${id}?tab=${encodeURIComponent(tab)}`}>{tab}</Link>)}</nav>{active === 'Chat' ? <ChatPanel matterId={id} /> : <><MatterWorkspaceTab id={id} tab={active} />{active === 'Notes' ? <section className="panel section-gap"><div className="panel-head"><h2>Add note</h2></div><div className="panel-body"><MatterNoteForm matterId={id} /></div></section> : null}</>}</main>
}
