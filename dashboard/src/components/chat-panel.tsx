'use client'

import { FormEvent, KeyboardEvent, useMemo, useState } from 'react'
import { BriefcaseBusiness, FileText, FolderOpen, LockKeyhole, Plus, Send, Sparkles } from 'lucide-react'
import { HermesSseParser } from '@/lib/sse'

type Message = { id: string; role: 'user' | 'assistant'; content: string }
type ChatOrganization = { id: string; name: string }
type ChatMatter = { id: string; organization_id?: string; reference_number?: string; title: string; client_name?: string }
type ChatDocument = { id: string; matter_id?: string; name: string; original_filename?: string | null; document_type?: string }

export function ChatPanel({ matterId, organizations = [], matters = [], documents = [], userName = 'You' }: { matterId?: string; organizations?: ChatOrganization[]; matters?: ChatMatter[]; documents?: ChatDocument[]; userName?: string }) {
  const fixedMatter = matterId ? matters.find((matter) => matter.id === matterId) : undefined
  const [messages, setMessages] = useState<Message[]>([])
  const [text, setText] = useState('')
  const [error, setError] = useState('')
  const [pending, setPending] = useState(false)
  const [organizationId, setOrganizationId] = useState(fixedMatter?.organization_id ?? organizations[0]?.id ?? '')
  const [selectedMatterId, setSelectedMatterId] = useState(matterId ?? '')
  const [documentId, setDocumentId] = useState('')
  const activeMatterId = matterId ?? selectedMatterId
  const activeMatter = matters.find((matter) => matter.id === activeMatterId) ?? fixedMatter
  const activeOrganizationId = activeMatter?.organization_id ?? organizationId
  const availableMatters = useMemo(() => matters.filter((matter) => !matter.organization_id || matter.organization_id === organizationId), [matters, organizationId])
  const availableDocuments = useMemo(() => documents.filter((document) => document.matter_id === activeMatterId), [documents, activeMatterId])
  const unavailable = !activeMatterId && !activeOrganizationId

  async function send(event: FormEvent) {
    event.preventDefault()
    const message = text.trim()
    if (!message || pending || unavailable) return
    const responseId = crypto.randomUUID()
    setText(''); setError(''); setPending(true)
    setMessages((value) => [...value, { id: crypto.randomUUID(), role: 'user', content: message }, { id: responseId, role: 'assistant', content: '' }])
    try {
      const response = await fetch('/api/chat', {
        method: 'POST', headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ message, matter_id: activeMatterId || null, organization_id: activeMatterId ? null : activeOrganizationId, document_id: documentId || null }),
      })
      if (!response.ok || !response.body) { const body = await response.json() as { error?: string }; throw new Error(body.error ?? 'Chat is unavailable.') }
      const reader = response.body.getReader(); const decoder = new TextDecoder(); const parser = new HermesSseParser(); let output = ''
      while (true) { const chunk = await reader.read(); const parsed = parser.push(decoder.decode(chunk.value, { stream: !chunk.done })); output += parsed.text.join(''); if (parsed.error) throw new Error(parsed.error); setMessages((value) => value.map((item) => item.id === responseId ? { ...item, content: output } : item)); if (chunk.done) break }
      const final = parser.finish(); output += final.text.join(''); if (final.error) throw new Error(final.error); setMessages((value) => value.map((item) => item.id === responseId ? { ...item, content: output } : item))
    } catch (reason) {
      setMessages((value) => value.filter((item) => item.id !== responseId))
      setError(reason instanceof Error ? reason.message : 'Chat is unavailable.')
    } finally { setPending(false) }
  }

  function selectOrganization(value: string) { setOrganizationId(value); setSelectedMatterId(''); setDocumentId('') }
  function selectMatter(value: string) { setSelectedMatterId(value); setDocumentId(''); const matter = matters.find((item) => item.id === value); if (matter?.organization_id) setOrganizationId(matter.organization_id) }
  function handleComposerKeyDown(event: KeyboardEvent<HTMLTextAreaElement>) {
    if (event.key !== 'Enter' || event.shiftKey || event.nativeEvent.isComposing) return
    event.preventDefault()
    event.currentTarget.form?.requestSubmit()
  }

  return <section className="caroline-chat">
    <h2 className="sr-only">Chat with Caroline</h2>
    <header className="chat-context-bar">
      <label className="context-select"><BriefcaseBusiness size={17} /><span><small>Workspace</small><select aria-label="Chat workspace" value={activeOrganizationId} onChange={(event) => selectOrganization(event.target.value)} disabled={Boolean(activeMatterId) || !organizations.length}>{organizations.map((organization) => <option key={organization.id} value={organization.id}>{organization.name}</option>)}</select></span></label>
      <label className="context-select"><FolderOpen size={17} /><span><small>Selected matter</small>{matterId ? <strong>{activeMatter ? `${activeMatter.reference_number ? `${activeMatter.reference_number} · ` : ''}${activeMatter.title}` : 'Authorized matter'}</strong> : <select aria-label="Chat matter" value={selectedMatterId} onChange={(event) => selectMatter(event.target.value)}><option value="">Organization-wide</option>{availableMatters.map((matter) => <option key={matter.id} value={matter.id}>{matter.reference_number ? `${matter.reference_number} · ` : ''}{matter.title}</option>)}</select>}</span></label>
      <label className="context-select"><FileText size={17} /><span><small>File context (optional)</small><select aria-label="Chat file context" value={documentId} onChange={(event) => setDocumentId(event.target.value)} disabled={!activeMatterId || !availableDocuments.length}><option value="">No file selected</option>{availableDocuments.map((document) => <option key={document.id} value={document.id}>{document.original_filename ?? document.name}</option>)}</select></span></label>
      <button className="button secondary new-chat" type="button" onClick={() => { setMessages([]); setError('') }}><Plus size={17} />New chat</button>
    </header>
    <div className="conversation" aria-live="polite">
      {messages.length ? messages.map((message) => <article key={message.id} className={`message ${message.role}`}><span className={`message-avatar ${message.role}`}>{message.role === 'assistant' ? <Sparkles size={19} /> : userName.split(/\s+/).map((part) => part[0]).join('').slice(0, 2).toUpperCase()}</span><div><header><strong>{message.role === 'assistant' ? 'Caroline' : userName}</strong></header><p>{message.content || 'Caroline is thinking…'}</p></div></article>) : <div className="chat-welcome"><span className="caroline-orb"><Sparkles size={28} /></span><h2>How can I help, {userName.split(' ')[0]}?</h2><p>{activeMatter ? `This conversation is securely scoped to ${activeMatter.reference_number ? `${activeMatter.reference_number} · ` : ''}${activeMatter.title}.` : 'Choose a matter when you want Caroline to work in a specific file context.'}</p></div>}
      {error ? <p className="form-error chat-error" role="alert">{error}</p> : null}
    </div>
    <form className="chat-compose" onSubmit={send}><textarea aria-label="Message Caroline" value={text} onChange={(event) => setText(event.target.value)} onKeyDown={handleComposerKeyDown} placeholder={activeMatter ? 'Ask Caroline about this matter…' : 'Ask Caroline about your workspace…'} maxLength={8000} disabled={unavailable} /><button className="send-button" type="submit" disabled={pending || unavailable || !text.trim()} aria-label="Send message"><Send size={20} /></button></form>
    <p className="chat-disclaimer"><LockKeyhole size={14} />Verified workspace context only. Caroline can make mistakes; review important information.</p>
  </section>
}
