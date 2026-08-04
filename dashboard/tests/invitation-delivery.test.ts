import { describe, expect, it, vi } from 'vitest'
import { deliverInvitationEmail, invitationAcceptedResponse, revokeUndeliveredInvitation, type InvitationAdminClient, type InvitationOtpClient } from '@/lib/invitation-delivery'
import { hasActiveOrganization } from '@/lib/auth-callback-contract'

function adminWith(error: { code?: string } | null) {
  const inviteUserByEmail = vi.fn().mockResolvedValue({ error })
  return { admin: { auth: { admin: { inviteUserByEmail } } } as InvitationAdminClient, inviteUserByEmail }
}

function otpWith(error: { code?: string } | null) {
  const signInWithOtp = vi.fn().mockResolvedValue({ error })
  return { otp: { auth: { signInWithOtp } } as InvitationOtpClient, signInWithOtp }
}

describe('invitation delivery', () => {
  it('uses the secret-key Admin invite only for a new user', async () => {
    const { admin, inviteUserByEmail } = adminWith(null); const createOtpClient = vi.fn()
    await expect(deliverInvitationEmail(admin, createOtpClient, 'new@example.test', { newUser: 'https://dashboard.test/auth/callback?invitation_id=11111111-1111-4111-8111-111111111111&setup_password=1', existingUser: 'https://dashboard.test/auth/callback?invitation_id=11111111-1111-4111-8111-111111111111' })).resolves.toBe(true)
    expect(inviteUserByEmail).toHaveBeenCalledOnce()
    expect(inviteUserByEmail).toHaveBeenCalledWith('new@example.test', { redirectTo: 'https://dashboard.test/auth/callback?invitation_id=11111111-1111-4111-8111-111111111111&setup_password=1' })
    expect(createOtpClient).not.toHaveBeenCalled()
  })

  it('uses an isolated publishable-key magic link for the confirmed-user email_exists code', async () => {
    const { admin } = adminWith({ code: 'email_exists' }); const { otp, signInWithOtp } = otpWith(null); const createOtpClient = vi.fn(() => otp)
    await expect(deliverInvitationEmail(admin, createOtpClient, 'existing@example.test', { newUser: 'https://dashboard.test/auth/callback?invitation_id=11111111-1111-4111-8111-111111111111&setup_password=1', existingUser: 'https://dashboard.test/auth/callback?invitation_id=11111111-1111-4111-8111-111111111111' })).resolves.toBe(true)
    expect(signInWithOtp).toHaveBeenCalledWith({ email: 'existing@example.test', options: { shouldCreateUser: false, emailRedirectTo: 'https://dashboard.test/auth/callback?invitation_id=11111111-1111-4111-8111-111111111111' } })
  })

  it('does not fall back for unrelated Admin errors', async () => {
    const { admin } = adminWith({ code: 'unexpected_failure' }); const createOtpClient = vi.fn()
    await expect(deliverInvitationEmail(admin, createOtpClient, 'user@example.test', { newUser: 'new', existingUser: 'existing' })).resolves.toBe(false)
    expect(createOtpClient).not.toHaveBeenCalled()
  })

  it('retains the compatibility fallback only for the official user_already_exists code', async () => {
    const { admin } = adminWith({ code: 'user_already_exists' }); const { otp } = otpWith(null)
    await expect(deliverInvitationEmail(admin, () => otp, 'user@example.test', { newUser: 'new', existingUser: 'existing' })).resolves.toBe(true)
  })

  it('fails closed when pending invitation cleanup cannot be recorded', async () => {
    await expect(revokeUndeliveredInvitation(async () => ({ error: new Error('RPC unavailable') }))).resolves.toBe(false)
    await expect(revokeUndeliveredInvitation(async () => ({ error: null }))).resolves.toBe(true)
  })

  it('keeps a later pending/no-send request generically accepted after a cleanup error', async () => {
    expect(await revokeUndeliveredInvitation(async () => ({ error: new Error('cleanup unavailable') }))).toBe(false)
    expect(invitationAcceptedResponse()).toEqual({ data: { accepted: true } })
    expect(invitationAcceptedResponse().data).not.toHaveProperty('sent')
  })

  it('allows returning login only when an active organization is present', () => {
    expect(hasActiveOrganization([])).toBe(false)
    expect(hasActiveOrganization([{ id: 'organization-a' }])).toBe(true)
  })
})
