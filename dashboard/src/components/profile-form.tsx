'use client'

import { FormEvent, useState } from 'react'
import { useRouter } from 'next/navigation'

export function ProfileForm({ initialName, email }: { initialName?: string | null; email?: string }) {
  const router = useRouter()
  const [message, setMessage] = useState('')
  const [pending, setPending] = useState(false)

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault(); setMessage(''); setPending(true)
    const payload = Object.fromEntries(new FormData(event.currentTarget))
    try {
      const response = await fetch('/api/mutations', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action: 'update_profile', payload }) })
      const body = await response.json() as { error?: string }
      if (!response.ok) throw new Error(body.error ?? 'Your profile could not be updated.')
      setMessage('Your name has been updated across the workspace.')
      router.refresh()
    } catch (error) { setMessage(error instanceof Error ? error.message : 'Your profile could not be updated.') } finally { setPending(false) }
  }

  return <form onSubmit={submit}><div className="form-grid"><label className="field">Display name<input name="display_name" minLength={2} maxLength={120} defaultValue={initialName ?? ''} placeholder="Your full name" required /></label><label className="field">Sign-in email<input value={email ?? ''} disabled /></label></div><p className="field-help">This verified profile name appears in Caroline’s chat context and activity attribution.</p><div className="form-actions"><button className="button" type="submit" disabled={pending}>{pending ? 'Saving…' : 'Save profile'}</button>{message ? <span aria-live="polite">{message}</span> : null}</div></form>
}
