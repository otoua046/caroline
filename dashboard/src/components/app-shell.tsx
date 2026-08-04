'use client'

import Link from 'next/link'
import { usePathname } from 'next/navigation'
import { useState } from 'react'
import { Activity, CalendarClock, FileText, HeartPulse, Home, Landmark, ListChecks, Menu, MessageSquare, Network, Settings, ShieldCheck, Users, UsersRound, X } from 'lucide-react'
import { BrandMark } from '@/components/brand-mark'

const items = [
  ['Overview', '/overview', Home], ['Clients', '/clients', UsersRound], ['Matters', '/matters', FileText], ['Consultations', '/consultations', CalendarClock], ['Tasks & deadlines', '/tasks', ListChecks], ['Documents', '/documents', FileText], ['Caroline activity', '/activity', Activity], ['Chat with Caroline', '/chat', MessageSquare], ['Users & access', '/users', Users], ['Integrations', '/integrations', Network], ['System health', '/system-health', HeartPulse], ['Settings', '/settings', Settings],
] as const

function Nav({ onNavigate }: { onNavigate?: () => void }) {
  const pathname = usePathname()
  return <nav className="nav" aria-label="Primary navigation">{items.map(([label, href, Icon]) => {
    const active = href === '/overview' ? pathname === href : pathname.startsWith(href)
    return <Link key={href} href={href} onClick={onNavigate} className={`nav-link ${active ? 'active' : ''} ${label.startsWith('Chat') ? 'chat' : ''}`}><Icon aria-hidden size={21} />{label}</Link>
  })}</nav>
}

export function AppShell({ children, email }: { children: React.ReactNode; email?: string }) {
  const [open, setOpen] = useState(false)
  return <div className="shell"><aside className="sidebar"><div className="brand"><BrandMark />Caroline</div><Nav /><div className="staff"><span className="avatar">{email?.slice(0, 1).toUpperCase() ?? 'U'}</span><div><div className="staff-name">Signed-in user</div><div className="staff-email">{email ?? 'Authenticated workspace'}</div></div></div></aside><main className="main"><header className="mobile-bar"><button className="button ghost" onClick={() => setOpen(true)} aria-label="Open navigation"><Menu size={20} /></button><span className="mobile-brand"><BrandMark />Caroline</span><form action="/api/auth/logout" method="post"><button className="button ghost" aria-label="Sign out">Sign out</button></form></header><div className="sheet" hidden={!open}><div className="panel-head"><strong>Navigation</strong><button className="button ghost" onClick={() => setOpen(false)} aria-label="Close navigation"><X size={18} /></button></div><Nav onNavigate={() => setOpen(false)} /></div><header className="utility"><label className="search"><Landmark size={20} /><input aria-label="Search or type a command" placeholder="Search or type a command…" /></label><div className="utility-user"><ShieldCheck size={18} />Authenticated workspace<form action="/api/auth/logout" method="post"><button className="button ghost" type="submit">Sign out</button></form></div></header>{children}</main></div>
}
