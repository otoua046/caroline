import { beforeEach, describe, expect, it, vi } from 'vitest'
import { NextRequest } from 'next/server'

const authMocks = vi.hoisted(() => ({ signInWithOtp: vi.fn(), signOut: vi.fn() }))

vi.mock('@/lib/env', () => ({
  env: { appUrl: 'https://dashboard.example' },
  hasSupabaseConfig: () => true,
}))
vi.mock('@/lib/security', () => ({ sameOrigin: () => true }))
vi.mock('@/lib/supabase/server', () => ({
  createClient: async () => ({ auth: { signInWithOtp: authMocks.signInWithOtp, signOut: authMocks.signOut } }),
}))

import { POST } from '@/app/api/auth/magic-link/route'
import { GET as callback } from '@/app/auth/callback/route'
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

  it('keeps callback failures and logout redirects on the configured public origin', async () => {
    const callbackResponse = await callback(new NextRequest('https://0.0.0.0:3000/auth/callback'))
    const logoutResponse = await logout(new NextRequest('https://0.0.0.0:3000/api/auth/logout', { method: 'POST' }))

    expect(callbackResponse.headers.get('location')).toBe('https://dashboard.example/login?error=callback_failed')
    expect(logoutResponse.headers.get('location')).toBe('https://dashboard.example/login')
    expect(authMocks.signOut).toHaveBeenCalledOnce()
  })
})
