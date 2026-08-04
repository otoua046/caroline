import { Inbox, type LucideIcon } from 'lucide-react'

export function PageHeader({ title, detail, action }: { title: string; detail?: string; action?: React.ReactNode }) { return <div className="page-header"><div><h1>{title}</h1>{detail ? <p>{detail}</p> : null}</div>{action}</div> }
export function Panel({ title, children, action }: { title: string; children: React.ReactNode; action?: React.ReactNode }) { return <section className="panel"><div className="panel-head"><h2>{title}</h2>{action}</div><div className="panel-body">{children}</div></section> }
export function EmptyState({ title, detail, action, icon: Icon = Inbox }: { title: string; detail: string; action?: React.ReactNode; icon?: LucideIcon }) { return <div className="empty"><span className="empty-icon"><Icon size={34} strokeWidth={1.5} /></span><h3>{title}</h3><p>{detail}</p>{action}</div> }
export function Status({ state }: { state: 'Healthy' | 'Unavailable' | 'Unknown' | string }) { const style = state === 'Healthy' ? 'healthy' : state === 'Unavailable' ? 'unavailable' : 'unknown'; return <span className={`status ${style}`}>{state}</span> }
