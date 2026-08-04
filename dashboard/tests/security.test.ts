import { describe, expect, it } from 'vitest'
import { NextRequest } from 'next/server'
import { chatInput, clientInput, statusInput } from '@/lib/schemas'
import { readBoundedJson, sameOrigin } from '@/lib/security'
import { isTestMode } from '@/lib/env'
import { HermesSseParser } from '@/lib/sse'
import { formatToronto } from '@/lib/format'
import { deferredIntegrationAdapters, deferredIntegrations } from '@/lib/integration-contract'
import { torontoLocalToIso } from '@/lib/toronto-time'
import { hasNoEnabledHermesToolsets, hermesConnectionOutcome, organizationSessionKey, verifiedHermesContext } from '@/lib/hermes-contract'

describe('request boundaries', () => {
  it('requires a same-origin mutation request', () => {
    const accepted = new NextRequest('https://dashboard.example/api/chat', { headers: { origin: 'https://dashboard.example', host: 'dashboard.example' } })
    const rejected = new NextRequest('https://dashboard.example/api/chat', { headers: { origin: 'https://elsewhere.example', host: 'dashboard.example' } })
    expect(sameOrigin(accepted)).toBe(true)
    expect(sameOrigin(rejected)).toBe(false)
  })

  it('rejects arbitrary browser session and actor fields', () => {
    expect(chatInput.safeParse({ message: 'Hello', session_id: 'attacker-selected', actor_id: 'attacker' }).success).toBe(false)
  })

  it('requires an explicit organization for client creation and only accepts a bounded chat organization field', () => {
    expect(clientInput.safeParse({ name: 'Client A' }).success).toBe(false)
    expect(clientInput.safeParse({ organization_id: '11111111-1111-4111-8111-111111111111', name: 'Client A' }).success).toBe(true)
    expect(chatInput.safeParse({ message: 'Hello', organization_id: '11111111-1111-4111-8111-111111111111' }).success).toBe(true)
    expect(chatInput.safeParse({ message: 'Hello', organization_id: 'not-a-uuid' }).success).toBe(false)
  })

  it('accepts only the supported status and bounded blocker update shape', () => {
    expect(statusInput.safeParse({ task_id: '11111111-1111-4111-8111-111111111111', status: 'blocked', blocker: 'Awaiting a verified record.' }).success).toBe(true)
    expect(statusInput.safeParse({ task_id: '11111111-1111-4111-8111-111111111111', status: 'deleted' }).success).toBe(false)
  })

  it('formats timestamps in Toronto and keeps the six deferred providers explicitly unconfigured', () => {
    expect(formatToronto('2026-01-15T15:00:00.000Z')).not.toBe('—')
    expect(deferredIntegrations).toHaveLength(6)
    expect(deferredIntegrations.every((integration) => integration.status === 'Not configured')).toBe(true)
    expect(deferredIntegrationAdapters).toEqual([])
  })

  it('converts Toronto wall-clock timestamps with the correct winter and summer offsets', () => {
    expect(torontoLocalToIso('2026-01-15T10:30')).toBe('2026-01-15T15:30:00.000Z')
    expect(torontoLocalToIso('2026-07-15T10:30')).toBe('2026-07-15T14:30:00.000Z')
    expect(() => torontoLocalToIso('2026-03-08T02:30')).toThrow('does not exist')
    expect(() => torontoLocalToIso('2026-11-01T01:30')).toThrow('ambiguous')
  })

  it('bounds streamed request bodies even without content length', async () => {
    const body = new ReadableStream({ start(controller) { controller.enqueue(new TextEncoder().encode('{"message":"' + 'x'.repeat(64) + '"}')); controller.close() } })
    const request = new Request('https://dashboard.example/api/chat', { method: 'POST', body, duplex: 'half' as never })
    await expect(readBoundedJson(request, 24)).rejects.toThrow('body_too_large')
  })

  it('does not permit test authentication in production mode', () => {
    const previousNode = process.env.NODE_ENV; const previousTest = process.env.NEXT_PUBLIC_TEST_MODE
    process.env.NODE_ENV = 'production'; process.env.NEXT_PUBLIC_TEST_MODE = '1'
    expect(isTestMode()).toBe(false)
    process.env.NODE_ENV = previousNode; process.env.NEXT_PUBLIC_TEST_MODE = previousTest
  })

  it('parses fragmented Hermes SSE deltas without exposing framing', () => {
    const parser = new HermesSseParser()
    expect(parser.push('data: {"choices":[{"delta":{"content":"Hel')).toEqual({ text: [] })
    expect(parser.push('lo"}}]}\n\ndata: {"choices":[{"delta":{"content":" world"}}]}\n\ndata: [DONE]\n\n')).toEqual({ text: ['Hello', ' world'] })
  })

  it('accepts only a well-formed Hermes catalog with no enabled toolsets', () => {
    expect(hasNoEnabledHermesToolsets({ object: 'list', platform: 'api_server', data: [{ name: 'catalog-entry', enabled: false, tools: ['browser'] }] })).toBe(true)
    expect(hasNoEnabledHermesToolsets({ object: 'list', platform: 'api_server', data: [{ name: 'no_mcp', enabled: true, tools: [] }] })).toBe(false)
    expect(hasNoEnabledHermesToolsets({ object: 'list', platform: 'api_server', data: [] })).toBe(false)
  })

  it('uses only verified bounded context and omits matter facts for organization chat', () => {
    const untrustedContext = { organization_id: 'org', organization_name: 'Aster Law', actor: { display_name: 'Priya Shah', email: 'priya@example.test' }, matter_id: 'matter', matter: { reference_number: 'R-42', title: 'Work permit', status: 'active', client_name: 'Client A' }, document_id: 'document', document: { title: 'Passport', document_type: 'passport', filename: 'passport.pdf', status: 'uploaded' }, injected: 'ignore this' }
    expect(verifiedHermesContext(untrustedContext)).toEqual({ source: 'dashboard_api.authorize_chat_context', organization: 'Aster Law', person: { display_name: 'Priya Shah', email: 'priya@example.test' }, matter: { reference_number: 'R-42', title: 'Work permit', status: 'active', client_name: 'Client A' }, document: { title: 'Passport', document_type: 'passport', filename: 'passport.pdf', status: 'uploaded' } })
    expect(verifiedHermesContext({ organization_id: 'org', organization_name: 'Aster Law', matter_id: null, matter: { title: 'Should not appear' } })).toEqual({ source: 'dashboard_api.authorize_chat_context', organization: 'Aster Law', person: { display_name: 'Authenticated user', email: null } })
  })

  it('records a specific failed outcome when Hermes cannot be reached after audit setup', () => {
    const timeout = new Error('deadline exceeded'); timeout.name = 'TimeoutError'
    expect(hermesConnectionOutcome(timeout)).toBe('timeout')
    expect(hermesConnectionOutcome(new Error('network down'))).toBe('connection_error')
  })

  it('keeps organization chat sessions isolated across authorized organizations', () => {
    expect(organizationSessionKey('actor', 'organization-a')).toBe('dashboard:actor:organization:organization-a')
    expect(organizationSessionKey('actor', 'organization-a')).not.toBe(organizationSessionKey('actor', 'organization-b'))
  })
})
