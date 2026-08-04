import { beforeEach, describe, expect, it, vi } from 'vitest'
import { NextRequest } from 'next/server'

const authMocks = vi.hoisted(() => ({ signInWithPassword: vi.fn(), resetPasswordForEmail: vi.fn(), updateUser: vi.fn(), signOut: vi.fn() }))
const apiMocks = vi.hoisted(() => ({ organizations: vi.fn() }))
const emailClientMocks = vi.hoisted(() => ({ createEmailLinkClient: vi.fn() }))

vi.mock('@/lib/env', () => ({ env: { appUrl: 'https://dashboard.example' }, hasSupabaseConfig: () => true }))
vi.mock('@/lib/dashboard-api', () => ({ dashboardApi: { organizations: apiMocks.organizations } }))
vi.mock('@/lib/supabase/server', () => ({
  createClient: async () => ({ auth: { signInWithPassword: authMocks.signInWithPassword, updateUser: authMocks.updateUser, signOut: authMocks.signOut } }),
  getVerifiedUser: async () => ({ id: 'user-id', email: 'person@example.test' }),
}))
vi.mock('@/lib/supabase/admin', () => ({ createEmailLinkClient: emailClientMocks.createEmailLinkClient }))

import { POST as signIn } from '@/app/api/auth/password/route'
import { POST as reset } from '@/app/api/auth/password/reset/route'
import { POST as update } from '@/app/api/auth/password/update/route'

function request(path: string, fields: Record<string, string>) {
  return new NextRequest(`https://dashboard.example${path}`, {
    method: 'POST',
    headers: { origin: 'https://dashboard.example', host: 'dashboard.example', 'content-type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams(fields),
  })
}

describe('password authentication routes', () => {
  beforeEach(() => {
    Object.values(authMocks).forEach((mock) => mock.mockReset())
    apiMocks.organizations.mockReset()
    emailClientMocks.createEmailLinkClient.mockReset()
    emailClientMocks.createEmailLinkClient.mockReturnValue({ auth: { resetPasswordForEmail: authMocks.resetPasswordForEmail } })
  })

  it('uses password sign-in and fails closed when the session has no active organization', async () => {
    authMocks.signInWithPassword.mockResolvedValue({ data: { session: {} }, error: null })
    apiMocks.organizations.mockResolvedValue([])

    const response = await signIn(request('/api/auth/password', { email: 'person@example.test', password: 'correct horse battery staple' }))

    expect(response.status).toBe(303)
    expect(response.headers.get('location')).toBe('https://dashboard.example/login?error=invalid_credentials')
    expect(authMocks.signInWithPassword).toHaveBeenCalledWith({ email: 'person@example.test', password: 'correct horse battery staple' })
    expect(authMocks.signOut).toHaveBeenCalledOnce()
  })

  it('returns the same invalid-credentials result for an authentication failure', async () => {
    authMocks.signInWithPassword.mockResolvedValue({ data: { session: null }, error: { code: 'invalid_credentials' } })

    const response = await signIn(request('/api/auth/password', { email: 'person@example.test', password: 'wrong password' }))

    expect(response.headers.get('location')).toBe('https://dashboard.example/login?error=invalid_credentials')
    expect(authMocks.signOut).not.toHaveBeenCalled()
  })

  it('sends password recovery through the fixed callback and keeps delivery failures opaque', async () => {
    authMocks.resetPasswordForEmail.mockResolvedValue({ error: { code: 'over_email_send_rate_limit' } })

    const response = await reset(request('/api/auth/password/reset', { email: 'person@example.test' }))

    expect(response.status).toBe(303)
    expect(response.headers.get('location')).toBe('https://dashboard.example/login?sent=recovery')
    expect(authMocks.resetPasswordForEmail).toHaveBeenCalledWith('person@example.test', { redirectTo: 'https://dashboard.example/auth/callback?type=recovery' })
    expect(emailClientMocks.createEmailLinkClient).toHaveBeenCalledOnce()
  })

  it('requires confirmation and signs out after a recovery password update', async () => {
    authMocks.updateUser.mockResolvedValue({ error: null })
    authMocks.signOut.mockResolvedValue({ error: null })

    const response = await update(request('/api/auth/password/update', { password: 'a secure password', password_confirmation: 'a secure password', mode: 'recovery' }))

    expect(response.status).toBe(303)
    expect(response.headers.get('location')).toBe('https://dashboard.example/login?sent=password_updated')
    expect(authMocks.updateUser).toHaveBeenCalledWith({ password: 'a secure password' })
    expect(authMocks.signOut).toHaveBeenCalledOnce()
  })
})
