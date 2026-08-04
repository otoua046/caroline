import { beforeEach, describe, expect, it, vi } from 'vitest'
import { NextRequest } from 'next/server'

const authMocks = vi.hoisted(() => ({ signInWithOtp: vi.fn(), signOut: vi.fn() }))
const emailClientMocks = vi.hoisted(() => ({ createEmailLinkClient: vi.fn() }))

vi.mock('@/lib/env', () => ({
  env: { appUrl: 'https://dashboard.example' },
  hasSupabaseConfig: () => true,
}))
vi.mock('@/lib/security', () => ({ sameOrigin: () => true, readBoundedForm: async (request: Request) => new URLSearchParams(await request.text()) }))
vi.mock('@/lib/supabase/server', () => ({
  createClient: async () => ({ auth: { signOut: authMocks.signOut } }),
}))
vi.mock('@/lib/supabase/admin', () => ({ createEmailLinkClient: emailClientMocks.createEmailLinkClient }))

import { POST } from '@/app/api/auth/magic-link/route'
import { POST as logout } from '@/app/api/auth/logout/route'

function requestMagicLink(email = 'person@example.test') {
  return new NextRequest('https://0.0.0.0:3000/api/auth/magic-link', {
    method: 'POST',
    headers: { origin: 'https://dashboard.example', 'content-type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({ email }),
  })
}

describe('magic-link request route', () => {
  beforeEach(() => {
    authMocks.signInWithOtp.mockReset()
    authMocks.signOut.mockReset()
    emailClientMocks.createEmailLinkClient.mockReset()
    emailClientMocks.createEmailLinkClient.mockReturnValue({ auth: { signInWithOtp: authMocks.signInWithOtp } })
    vi.spyOn(console, 'warn').mockImplementation(() => undefined)
  })

  it('shows the same neutral confirmation when an address is not registered', async () => {
    authMocks.signInWithOtp.mockResolvedValue({ error: { code: 'otp_disabled' } })

    const response = await POST(requestMagicLink())

    expect(response.headers.get('location')).toBe('https://dashboard.example/login?sent=1')
    expect(authMocks.signInWithOtp).toHaveBeenCalledWith({
      email: 'person@example.test',
      options: { shouldCreateUser: false, emailRedirectTo: 'https://dashboard.example/auth/callback' },
    })
    expect(emailClientMocks.createEmailLinkClient).toHaveBeenCalledOnce()
  })

  it('keeps downstream delivery failures opaque while recording their safe error code', async () => {
    authMocks.signInWithOtp.mockResolvedValue({ error: { code: 'over_email_send_rate_limit' } })

    const response = await POST(requestMagicLink())

    expect(response.headers.get('location')).toBe('https://dashboard.example/login?sent=1')
    expect(console.warn).toHaveBeenCalledWith('Magic-link request was not delivered by Supabase Auth.', { code: 'over_email_send_rate_limit' })
  })

  it('shows the neutral confirmation when delivery is accepted', async () => {
    authMocks.signInWithOtp.mockResolvedValue({ error: null })

    const response = await POST(requestMagicLink())

    expect(response.headers.get('location')).toBe('https://dashboard.example/login?sent=1')
  })

  it('keeps logout redirects on the configured public origin', async () => {
    const logoutResponse = await logout(new NextRequest('https://0.0.0.0:3000/api/auth/logout', { method: 'POST' }))

    expect(logoutResponse.headers.get('location')).toBe('https://dashboard.example/login')
    expect(authMocks.signOut).toHaveBeenCalledOnce()
  })
})
