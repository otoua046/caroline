import { describe, expect, it } from 'vitest'
import { filterClients, filterMatters } from '@/components/record-tables'
import { filterDeadlines } from '@/components/deadline-table'

describe('record table controls', () => {
  it('filters clients by status and applies the selected sort', () => {
    const rows = filterClients([{ id: '1', name: 'Zeta', status: 'active' }, { id: '2', name: 'Alpha', status: 'inactive' }, { id: '3', name: 'Beta', status: 'active' }], '', 'active', 'name_desc')
    expect(rows.map((row) => row.name)).toEqual(['Zeta', 'Beta'])
  })

  it('filters matters across status, assignee, type, and client before sorting', () => {
    const rows = filterMatters([{ id: '1', title: 'Work permit', client_name: 'Aster', status: 'active', assigned_staff: [{ actor_id: 'a', name: 'Alex', access_level: 'manage' }], matter_type_name: 'work' }, { id: '2', title: 'Study permit', client_name: 'Birch', status: 'intake', assigned_staff: [{ actor_id: 'b', name: 'Blair', access_level: 'write' }], matter_type_name: 'study' }, { id: '3', title: 'Extension', client_name: 'Aster', status: 'active', assigned_staff: [{ actor_id: 'a', name: 'Alex', access_level: 'manage' }], matter_type_name: 'work' }], '', 'active', 'Alex', 'work', 'Aster', 'title_desc')
    expect(rows.map((row) => row.title)).toEqual(['Work permit', 'Extension'])
  })

  it('filters deadlines by matter and timing, then sorts by due date', () => {
    const rows = filterDeadlines([{ id: '1', title: 'Later', matter_name: 'Aster', due_at: '2026-08-06T14:00:00.000Z' }, { id: '2', title: 'Overdue', matter_name: 'Aster', due_at: '2026-08-01T14:00:00.000Z' }, { id: '3', title: 'Other matter', matter_name: 'Birch', due_at: '2026-08-04T14:00:00.000Z' }], 'Aster', 'overdue', 'due_asc', new Date('2026-08-03T12:00:00.000Z'))
    expect(rows.map((row) => row.title)).toEqual(['Overdue'])
  })
})
