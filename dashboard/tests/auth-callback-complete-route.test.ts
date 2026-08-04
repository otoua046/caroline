import { beforeEach, describe, expect, it, vi } from 'vitest'
import { NextRequest } from 'next/server'
import { callbackCompletionPayload } from '@/lib/auth-callback-contract'

const authMocks = vi.hoisted(() => ({ exchangeCodeForSession: vi.fn(), signOut: vi.fn() }))
const apiMocks = vi.hoisted(() => ({ organizations: vi.fn(), rpc: vi.fn() }))
const userMocks = vi.hoisted(() => ({ getVerifiedUser: vi.fn() }))

vi.mock('@/lib/env', () => ({ env: { appUrl: 'https://dashboard.example' } }))
vi.mock('@/lib/dashboard-api', () => ({ dashboardApi: apiMocks }))
vi.mock('@/lib/supabase/server', () => ({ createClient: async () => ({ auth: authMocks }), getVerifiedUser: userMocks.getVerifiedUser }))

import { POST } from '@/app/api/auth/callback/complete/route'

const invitationId = '11111111-1111-4111-8111-111111111111'

function request(body: Record<string, unknown>, origin = 'https://dashboard.example') {
  return new NextRequest('https://dashboard.example/api/auth/callback/complete', {
    method: 'POST',
    headers: { origin, host: 'dashboard.example', 'content-type': 'application/json' },
    body: JSON.stringify(body),
  })
}

describe('auth callback completion', () => {
  beforeEach(() => {
    Object.values(authMocks).forEach((mock) => mock.mockReset())
    Object.values(apiMocks).forEach((mock) => mock.mockReset())
    userMocks.getVerifiedUser.mockReset().mockResolvedValue({ id: 'user-id' })
    apiMocks.organizations.mockResolvedValue([{ id: 'organization-id' }])
    apiMocks.rpc.mockResolvedValue({ error: null })
  })

  it('completes an authenticated implicit session without exchanging a code', async () => {
    const response = await POST(request({}))

    expect(response.status).toBe(200)
    await expect(response.json()).resolves.toEqual({ destination: '/overview' })
    expect(authMocks.exchangeCodeForSession).not.toHaveBeenCalled()
  })

  it('supports an already-issued PKCE code only when no authenticated session exists', async () => {
    authMocks.exchangeCodeForSession.mockResolvedValue({ error: null })

    const response = await POST(request({ code: 'compatibility-code' }))

    expect(response.status).toBe(200)
    expect(authMocks.exchangeCodeForSession).toHaveBeenCalledWith('compatibility-code')
  })

  it('exchanges a supplied PKCE code before accepting an existing session', async () => {
    authMocks.exchangeCodeForSession.mockResolvedValue({ error: { code: 'invalid_flow_state' } })

    const response = await POST(request({ code: 'expired-compatibility-code' }))

    expect(response.status).toBe(401)
    expect(authMocks.exchangeCodeForSession).toHaveBeenCalledWith('expired-compatibility-code')
    expect(userMocks.getVerifiedUser).not.toHaveBeenCalled()
  })

  it('accepts a new-user invitation before routing to password setup', async () => {
    const response = await POST(request({ invitation_id: invitationId, setup_password: true }))

    expect(apiMocks.rpc).toHaveBeenCalledWith('accept_invitation_by_id', { p_invitation_id: invitationId })
    await expect(response.json()).resolves.toEqual({ destination: '/auth/set-password' })
  })

  it('accepts an existing-user invitation without forcing a password reset', async () => {
    const response = await POST(request({ invitation_id: invitationId }))

    await expect(response.json()).resolves.toEqual({ destination: '/overview' })
  })

  it('routes recovery only to the fixed password setup destination', async () => {
    const response = await POST(request({ recovery: true, next: 'https://attacker.example' }))

    await expect(response.json()).resolves.toEqual({ destination: '/auth/set-password?mode=recovery' })
  })

  it('signs out and fails closed when no active organization is available', async () => {
    apiMocks.organizations.mockResolvedValue([])

    const response = await POST(request({}))

    expect(response.status).toBe(403)
    expect(authMocks.signOut).toHaveBeenCalledOnce()
  })

  it('rejects cross-origin completion requests', async () => {
    const response = await POST(request({}, 'https://attacker.example'))

    expect(response.status).toBe(403)
    expect(userMocks.getVerifiedUser).not.toHaveBeenCalled()
  })

  it('never includes invitation or fragment credentials in the completion payload', () => {
    const payload = callbackCompletionPayload(new URLSearchParams(`invitation_id=${invitationId}&setup_password=1&code=code`), 'recovery', true)

    expect(payload).toEqual({ invitation_id: invitationId, setup_password: true, recovery: true })
    expect(payload).not.toHaveProperty('invitation_token')
    expect(payload).not.toHaveProperty('access_token')
    expect(payload).not.toHaveProperty('refresh_token')
  })
})
