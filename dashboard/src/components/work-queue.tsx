'use client'

import { useMemo, useState } from 'react'
import { useRouter } from 'next/navigation'
import type { Matter, Task, UserAccess } from '@/lib/dashboard-api'
import { formatToronto } from '@/lib/format'
import { torontoLocalToIso } from '@/lib/toronto-time'

const statuses = ['open', 'in_progress', 'blocked', 'completed'] as const

async function mutate(action: string, payload: Record<string, unknown>) {
  const response = await fetch('/api/mutations', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action, payload }) })
  const body = await response.json() as { error?: string }
  if (!response.ok) throw new Error(body.error ?? 'The request could not be completed.')
}

export function WorkQueue({ tasks, matters }: { tasks: Task[]; matters: Matter[] }) {
  const router = useRouter()
  const [query, setQuery] = useState('')
  const [status, setStatus] = useState('all')
  const [priority, setPriority] = useState('all')
  const [matter, setMatter] = useState('all')
  const [message, setMessage] = useState('')
  const [drafts, setDrafts] = useState<Record<string, { status: string; blocker: string }>>({})
  const rows = useMemo(() => tasks.filter((task) => {
    const haystack = `${task.title} ${task.client_name ?? ''} ${task.matter_title ?? ''} ${task.assigned_to ?? ''} ${task.blocker ?? ''}`.toLowerCase()
    return haystack.includes(query.toLowerCase()) && (status === 'all' || task.status === status) && (priority === 'all' || (task.priority ?? 'normal') === priority) && (matter === 'all' || task.matter_id === matter)
  }), [tasks, query, status, priority, matter])
  const groups = useMemo(() => {
    const now = new Date()
    const soon = new Date(now.getTime() + 7 * 24 * 60 * 60_000)
    return [
      { label: 'Overdue', tone: 'overdue-group', tasks: rows.filter((task) => task.due_at && new Date(task.due_at) < now) },
      { label: 'Due soon', tone: 'soon-group', tasks: rows.filter((task) => task.due_at && new Date(task.due_at) >= now && new Date(task.due_at) <= soon) },
      { label: 'Later', tone: 'later-group', tasks: rows.filter((task) => !task.due_at || new Date(task.due_at) > soon) },
    ]
  }, [rows])
  function draft(task: Task) { return drafts[task.id] ?? { status: task.status ?? 'open', blocker: task.blocker ?? '' } }
  async function update(task: Task) { const next = draft(task); try { setMessage(''); await mutate('update_task_status', { task_id: task.id, status: next.status, blocker: next.blocker || undefined }); setMessage('Task status updated.'); router.refresh() } catch (error) { setMessage(error instanceof Error ? error.message : 'The task could not be updated.') } }
  return <>
    <nav className="queue-tabs" aria-label="Tasks and deadlines views"><span className="queue-tab active">Work queue</span><a className="queue-tab" href="#deadlines">Deadlines</a></nav>
    <div className="queue-filters">
      <input className="table-filter" value={query} onChange={(event) => setQuery(event.target.value)} placeholder="Filter tasks" aria-label="Filter tasks" />
      <select aria-label="Filter task status" value={status} onChange={(event) => setStatus(event.target.value)}><option value="all">All statuses</option>{statuses.map((value) => <option key={value} value={value}>{value.replace('_', ' ')}</option>)}</select>
      <select aria-label="Filter task priority" value={priority} onChange={(event) => setPriority(event.target.value)}><option value="all">All priorities</option><option value="urgent">Urgent</option><option value="high">High</option><option value="normal">Normal</option><option value="low">Low</option></select>
      <select aria-label="Filter task matter" value={matter} onChange={(event) => setMatter(event.target.value)}><option value="all">All matters</option>{matters.map((item) => <option value={item.id} key={item.id}>{item.title}</option>)}</select>
    </div>
    <div className="queue-groups">{groups.map((group) => <section className={`queue-group ${group.tone}`} key={group.label}><div className="queue-group-head"><h3>{group.label}</h3><span>{group.tasks.length} {group.tasks.length === 1 ? 'item' : 'items'}</span></div>{group.tasks.length ? <div className="table-wrap"><table className="table queue-table"><thead><tr><th>Task</th><th>Client</th><th>Matter</th><th>Assignee</th><th>Due (Toronto)</th><th>Priority</th><th>Blocker</th><th>Status</th><th>Detail</th></tr></thead><tbody>{group.tasks.map((task) => { const next = draft(task); return <tr key={task.id}><td data-label="Task"><strong>{task.title}</strong></td><td data-label="Client">{task.client_name ?? '—'}</td><td data-label="Matter">{task.matter_title ?? '—'}</td><td data-label="Assignee">{task.assigned_to ?? 'Unassigned'}</td><td data-label="Due (Toronto)" className={task.due_at && new Date(task.due_at) < new Date() ? 'overdue' : ''}>{formatToronto(task.due_at)}</td><td data-label="Priority"><span className={`priority ${(task.priority ?? 'normal').toLowerCase()}`}>{task.priority ?? 'normal'}</span></td><td data-label="Blocker"><textarea aria-label={`Blocker for ${task.title}`} value={next.blocker} onChange={(event) => setDrafts((value) => ({ ...value, [task.id]: { ...next, blocker: event.target.value } }))} placeholder="No blocker" maxLength={2000} /></td><td data-label="Status"><div className="task-status-control"><select aria-label={`Status for ${task.title}`} value={next.status} onChange={(event) => setDrafts((value) => ({ ...value, [task.id]: { ...next, status: event.target.value } }))}>{statuses.map((value) => <option key={value} value={value}>{value.replace('_', ' ')}</option>)}</select><button type="button" className="button ghost" onClick={() => void update(task)}>Save</button></div></td><td data-label="Detail"><details className="task-details"><summary>Details</summary><dl><div><dt>Task ID</dt><dd>{task.id}</dd></div><div><dt>Matter</dt><dd>{task.matter_title ?? '—'}</dd></div><div><dt>Client</dt><dd>{task.client_name ?? '—'}</dd></div><div><dt>Assignee</dt><dd>{task.assigned_to ?? 'Unassigned'}</dd></div><div><dt>Due (Toronto)</dt><dd>{formatToronto(task.due_at)}</dd></div><div><dt>Priority</dt><dd>{task.priority ?? 'normal'}</dd></div><div><dt>Status</dt><dd>{task.status ?? 'open'}</dd></div><div><dt>Blocker</dt><dd>{task.blocker ?? 'None recorded'}</dd></div></dl></details></td></tr> })}</tbody></table></div> : <p className="queue-group-empty">No {group.label.toLowerCase()} work.</p>}</section>)}</div>
    {rows.length === 0 ? <p className="table-empty">No tasks match these filters.</p> : null}{message ? <p className="form-success" aria-live="polite">{message}</p> : null}
  </>
}

export function WorkCreateForms({ matters, users }: { matters: Matter[]; users: UserAccess[] }) {
  const router = useRouter(); const [message, setMessage] = useState('')
  const members = users.filter((user) => user.membership_status === 'active')
  async function submit(event: React.FormEvent<HTMLFormElement>, action: 'create_task' | 'create_deadline') { event.preventDefault(); const data = Object.fromEntries(new FormData(event.currentTarget)); try { const torontoDueAt = typeof data.due_at === 'string' && data.due_at ? torontoLocalToIso(data.due_at) : undefined; setMessage(''); await mutate(action, { ...data, due_at: torontoDueAt, assigned_actor_id: data.assigned_actor_id || null, blocker: data.blocker || undefined }); event.currentTarget.reset(); setMessage(action === 'create_task' ? 'Task created.' : 'Deadline created.'); router.refresh() } catch (error) { setMessage(error instanceof Error ? error.message : 'The request could not be completed.') } }
  if (!matters.length) return <p className="table-empty">An authorized matter is required before creating work.</p>
  return <div className="panels two-columns"><section className="panel"><div className="panel-head"><h2>Create task</h2></div><div className="panel-body"><form onSubmit={(event) => void submit(event, 'create_task')}><div className="form-grid"><label className="field">Matter<select name="matter_id" required>{matters.map((item) => <option value={item.id} key={item.id}>{item.title}</option>)}</select></label><label className="field">Task title<input name="title" required maxLength={240} /></label><label className="field">Due (Toronto time)<input name="due_at" type="datetime-local" /></label><label className="field">Priority<select name="priority" defaultValue="normal"><option value="urgent">Urgent</option><option value="high">High</option><option value="normal">Normal</option><option value="low">Low</option></select></label><label className="field">Assignee<select name="assigned_actor_id"><option value="">Unassigned</option>{members.map((user) => <option value={user.actor_id} key={user.actor_id}>{user.display_name}</option>)}</select></label><label className="field full-span">Blocker<textarea name="blocker" maxLength={2000} placeholder="Describe what is preventing progress, if anything." /></label></div><div className="form-actions"><button className="button">Create task</button></div></form></div></section><section className="panel"><div className="panel-head"><h2>Add deadline</h2></div><div className="panel-body"><form onSubmit={(event) => void submit(event, 'create_deadline')}><div className="form-grid"><label className="field">Matter<select name="matter_id" required>{matters.map((item) => <option value={item.id} key={item.id}>{item.title}</option>)}</select></label><label className="field">Deadline title<input name="title" required maxLength={240} /></label><label className="field">Due (Toronto time)<input name="due_at" type="datetime-local" required /></label></div><div className="form-actions"><button className="button">Add deadline</button></div></form></div></section>{message ? <p className="form-success" aria-live="polite">{message}</p> : null}</div>
}
