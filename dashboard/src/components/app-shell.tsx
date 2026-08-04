'use client'

import Link from 'next/link'
import { usePathname, useRouter } from 'next/navigation'
import { useEffect, useRef, useState } from 'react'
import { Activity, Bell, BriefcaseBusiness, CalendarClock, ChevronDown, ChevronLeft, ChevronRight, ChevronsUpDown, FileText, HeartPulse, Home, ListChecks, LogOut, Menu, Moon, Network, Search, Settings, Sparkles, Sun, Users, UsersRound, X } from 'lucide-react'
import { BrandMark } from '@/components/brand-mark'

const items = [
  ['Overview', '/overview', Home], ['Clients', '/clients', UsersRound], ['Matters', '/matters', BriefcaseBusiness], ['Consultations', '/consultations', CalendarClock], ['Tasks & deadlines', '/tasks', ListChecks], ['Documents', '/documents', FileText], ['Chat with Caroline', '/chat', Sparkles], ['Caroline activity', '/activity', Activity], ['Users & access', '/users', Users], ['Integrations', '/integrations', Network], ['System health', '/system-health', HeartPulse], ['Settings', '/settings', Settings],
] as const

function Nav({ collapsed = false, onNavigate }: { collapsed?: boolean; onNavigate?: () => void }) {
  const pathname = usePathname()
  return <nav className="nav" aria-label="Primary navigation">{items.map(([label, href, Icon]) => {
    const active = href === '/overview' ? pathname === href : pathname.startsWith(href)
    return <Link key={href} href={href} title={collapsed ? label : undefined} onClick={onNavigate} className={`nav-link ${active ? 'active' : ''} ${label.startsWith('Chat') ? 'chat' : ''}`}><Icon aria-hidden size={20} /><span>{label}</span></Link>
  })}</nav>
}

function initials(name: string) {
  const parts = name.trim().split(/\s+/).filter(Boolean)
  return (parts.length > 1 ? `${parts[0][0]}${parts.at(-1)?.[0]}` : parts[0]?.slice(0, 2) || 'U').toUpperCase()
}

function AccountMenu({ name, roleName, email, mobile = false }: { name: string; roleName?: string; email?: string; mobile?: boolean }) {
  return <details className={`staff-menu ${mobile ? 'mobile-account-menu' : ''}`}>
    <summary className="staff" aria-label="Open account menu"><span className="avatar">{initials(name)}</span><span className="staff-copy"><span className="staff-name">{name}</span><span className="staff-role">{roleName ?? 'Workspace member'}</span></span><ChevronsUpDown className="staff-menu-chevron" size={19} aria-hidden /></summary>
    <div className="account-popover">
      <div className="account-identity"><strong>{name}</strong><span>{email}</span></div>
      <Link className="account-menu-action" href="/settings"><Settings size={21} />Settings</Link>
      <form action="/api/auth/logout" method="post"><button className="account-menu-action" type="submit"><LogOut size={21} />Sign out</button></form>
    </div>
  </details>
}

export function AppShell({ children, email, displayName, workspaceName, roleName }: { children: React.ReactNode; email?: string; displayName?: string; workspaceName?: string; roleName?: string }) {
  const router = useRouter()
  const searchRef = useRef<HTMLInputElement>(null)
  const [mobileOpen, setMobileOpen] = useState(false)
  const [collapsed, setCollapsed] = useState(false)
  const name = displayName?.trim() || email?.split('@')[0] || 'Workspace member'
  const workspace = workspaceName ?? 'Authorized workspace'

  useEffect(() => {
    const onKeyDown = (event: KeyboardEvent) => {
      if ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === 'k') { event.preventDefault(); searchRef.current?.focus() }
    }
    window.addEventListener('keydown', onKeyDown)
    return () => window.removeEventListener('keydown', onKeyDown)
  }, [])

  function toggleSidebar() {
    const next = !collapsed
    setCollapsed(next)
    localStorage.setItem('caroline-sidebar', next ? 'collapsed' : 'expanded')
  }

  function toggleTheme() {
    const next = document.documentElement.dataset.theme === 'dark' ? 'light' : 'dark'
    document.documentElement.dataset.theme = next
    localStorage.setItem('caroline-theme', next)
  }

  function submitSearch(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault()
    const query = new FormData(event.currentTarget).get('q')?.toString().trim()
    if (query) router.push(`/matters?q=${encodeURIComponent(query)}`)
  }

  return <div className={`shell ${collapsed ? 'sidebar-collapsed' : ''}`}>
    <aside className="sidebar">
      <div className="brand-row"><Link href="/overview" className="brand" title="Caroline"><BrandMark /><span>Caroline</span></Link><button className="icon-button collapse-toggle" type="button" onClick={toggleSidebar} aria-label={collapsed ? 'Expand sidebar' : 'Collapse sidebar'}>{collapsed ? <ChevronRight size={18} /> : <ChevronLeft size={18} />}</button></div>
      <div className="workspace-switcher" title={collapsed ? workspace : undefined}><BriefcaseBusiness size={18} /><span><small>Workspace</small><strong>{workspace}</strong></span>{!collapsed ? <ChevronDown size={16} aria-hidden /> : null}</div>
      <Nav collapsed={collapsed} />
      <AccountMenu name={name} roleName={roleName} email={email} />
    </aside>
    <main className="main">
      <header className="mobile-bar"><button className="icon-button" onClick={() => setMobileOpen(true)} aria-label="Open navigation"><Menu size={20} /></button><Link href="/overview" className="mobile-brand"><BrandMark />Caroline</Link><button className="icon-button theme-toggle" onClick={toggleTheme} aria-label="Toggle color theme"><span className="theme-icon-light"><Moon size={19} /></span><span className="theme-icon-dark"><Sun size={19} /></span></button></header>
      <div className="sheet" hidden={!mobileOpen}><div className="panel-head"><div><strong>{workspace}</strong><small>{name}</small></div><button className="icon-button" onClick={() => setMobileOpen(false)} aria-label="Close navigation"><X size={18} /></button></div><Nav onNavigate={() => setMobileOpen(false)} /><AccountMenu name={name} roleName={roleName} email={email} mobile /></div>
      <header className="utility">
        <form className="search" role="search" onSubmit={submitSearch}><Search size={21} aria-hidden /><input ref={searchRef} name="q" aria-label="Search clients, matters, and documents" placeholder="Search clients, matters, documents…" /><kbd>⌘ K</kbd></form>
        <div className="utility-actions"><button className="icon-button notification-button" type="button" aria-label="Notifications"><Bell size={20} /><span className="notification-dot" /></button><span className="utility-divider" /><button className="icon-button theme-toggle" type="button" onClick={toggleTheme} aria-label="Toggle color theme"><span className="theme-icon-light"><Moon size={21} /></span><span className="theme-icon-dark"><Sun size={21} /></span></button><Link className="ask-caroline" href="/chat"><Sparkles size={20} />Ask Caroline</Link><span className="utility-divider" /><div className="header-person"><span className="avatar compact">{initials(name)}</span><span><strong>{name}</strong><small>{workspace}</small></span></div></div>
      </header>
      {children}
    </main>
  </div>
}
