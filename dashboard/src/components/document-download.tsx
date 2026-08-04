'use client'

import { useState } from 'react'

export function DocumentDownload({ id }: { id: string }) {
  const [error, setError] = useState('')
  async function request() { setError(''); const response = await fetch(`/api/documents/${id}/download`, { method: 'POST' }); const body = await response.json() as { url?: string; error?: string }; if (!response.ok || !body.url) return setError(body.error ?? 'A download link could not be created.'); window.open(body.url, '_blank', 'noopener,noreferrer') }
  return <span><button className="button ghost" type="button" onClick={request}>Request download</button>{error ? <span className="form-error" role="alert"> {error}</span> : null}</span>
}
