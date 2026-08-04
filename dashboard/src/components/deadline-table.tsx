'use client'

import { useMemo, useState } from 'react'
import type { Deadline } from '@/lib/dashboard-api'
import { formatToronto } from '@/lib/format'

export type DeadlineTiming = 'all' | 'overdue' | 'upcoming'
export type DeadlineSort = 'due_asc' | 'due_desc' | 'matter'

export function filterDeadlines(deadlines: Deadline[], matter: string, timing: DeadlineTiming, sort: DeadlineSort, now = new Date()) {
  return [...deadlines.filter((deadline) => {
    const due = deadline.due_at ? new Date(deadline.due_at) : null
    return (matter === 'all' || deadline.matter_name === matter) && (timing === 'all' || (timing === 'overdue' ? Boolean(due && due < now) : Boolean(due && due >= now)))
  })].sort((left, right) => {
    if (sort === 'matter') return (left.matter_name ?? '').localeCompare(right.matter_name ?? '') || left.title.localeCompare(right.title)
    const leftTime = left.due_at ? new Date(left.due_at).getTime() : Number.MAX_SAFE_INTEGER
    const rightTime = right.due_at ? new Date(right.due_at).getTime() : Number.MAX_SAFE_INTEGER
    return sort === 'due_desc' ? rightTime - leftTime : leftTime - rightTime
  })
}

export function DeadlineTable({ deadlines }: { deadlines: Deadline[] }) {
  const [matter, setMatter] = useState('all')
  const [timing, setTiming] = useState<DeadlineTiming>('all')
  const [sort, setSort] = useState<DeadlineSort>('due_asc')
  const matters = useMemo(() => [...new Set(deadlines.map((deadline) => deadline.matter_name).filter(Boolean))] as string[], [deadlines])
  const rows = useMemo(() => filterDeadlines(deadlines, matter, timing, sort), [deadlines, matter, timing, sort])
  return <><div className="table-controls"><select aria-label="Filter deadline matter" value={matter} onChange={(event) => setMatter(event.target.value)}><option value="all">All matters</option>{matters.map((value) => <option value={value} key={value}>{value}</option>)}</select><select aria-label="Filter deadline timing" value={timing} onChange={(event) => setTiming(event.target.value as DeadlineTiming)}><option value="all">All dates</option><option value="overdue">Overdue</option><option value="upcoming">Upcoming</option></select><select aria-label="Sort deadlines" value={sort} onChange={(event) => setSort(event.target.value as DeadlineSort)}><option value="due_asc">Due date: soonest</option><option value="due_desc">Due date: latest</option><option value="matter">Matter</option></select></div><div className="table-wrap"><table className="table"><thead><tr><th>Deadline</th><th>Matter</th><th>Due (Toronto)</th></tr></thead><tbody>{rows.map((item) => <tr key={item.id}><td data-label="Deadline">{item.title}</td><td data-label="Matter">{item.matter_name ?? '—'}</td><td data-label="Due (Toronto)" className={item.due_at && new Date(item.due_at) < new Date() ? 'overdue' : ''}>{formatToronto(item.due_at)}</td></tr>)}</tbody></table></div>{rows.length === 0 ? <p className="table-empty">No deadlines match these controls.</p> : null}</>
}
