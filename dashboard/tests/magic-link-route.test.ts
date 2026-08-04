import { beforeEach, describe, expect, it, vi } from 'vitest'
import { NextRequest } from 'next/server'

const authMocks = vi.hoisted(() => ({ signInWithOtp: vi.fn() }))

vi.mock('@/lib/env', () => ({
  env: { appUrl: 'https://dashboard.example' },
  hasSupabaseConfig: () => true,
}))
vi.mock('@/lib/security', () => ({ sameOrigin: () => true }))
vi.mock('@/lib/supabase/server', () => ({
  createClient: async () => ({ auth: { signInWithOtp: authMocks.signInWithOtp } }),
}))

import { POST } from '@/app/api/auth/magic-link/route'

function requestMagicLink(email = 'person@example.test') {
  return new NextRequest('https://dashboard.example/api/auth/magic-link', {
    method: 'POST',
    headers: { origin: 'https://dashboard.example', 'content-type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({ email }),
  })
}

describe('magic-link request route', () => {
  beforeEach(() => {
    authMocks.signInWithOtp.mockReset()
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
})
