'use client'

import { FormEvent, useState } from 'react'

export function MatterNoteForm({ matterId }: { matterId: string }) {
  const [message, setMessage] = useState('')
  async function submit(event: FormEvent<HTMLFormElement>) { event.preventDefault(); setMessage(''); const body = new FormData(event.currentTarget); const response = await fetch('/api/mutations', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action: 'create_note', payload: { matter_id: matterId, body: body.get('body') } }) }); setMessage(response.ok ? 'Note saved.' : 'The note could not be saved.'); if (response.ok) event.currentTarget.reset() }
  return <form onSubmit={submit}><label className="field">Note<textarea name="body" required maxLength={10000} /></label><div className="form-actions"><button className="button" type="submit">Add note</button>{message ? <span aria-live="polite">{message}</span> : null}</div></form>
}
