type AuthError = { code?: string } | null

export type InvitationAdminClient = {
  auth: { admin: { inviteUserByEmail: (email: string, options: { redirectTo: string }) => Promise<{ error: AuthError }> } }
}

export type InvitationOtpClient = {
  auth: { signInWithOtp: (input: { email: string; options: { shouldCreateUser: false; emailRedirectTo: string } }) => Promise<{ error: AuthError }> }
}

export type InvitationCleanupResult = { error: unknown | null }

const existingUserCodes = new Set(['email_exists', 'user_already_exists'])

/**
 * The Admin API creates a new invitation with the password-setup callback; only
 * its documented existing-user code uses a publishable-key magic link callback.
 * Other failures remain indistinguishable.
 */
export async function deliverInvitationEmail(admin: InvitationAdminClient, createOtpClient: () => InvitationOtpClient | null, email: string, callbacks: { newUser: string; existingUser: string }) {
  const invited = await admin.auth.admin.inviteUserByEmail(email, { redirectTo: callbacks.newUser })
  if (!invited.error) return true
  if (!existingUserCodes.has(invited.error.code ?? '')) return false
  const otp = createOtpClient()
  if (!otp) return false
  const magicLink = await otp.auth.signInWithOtp({ email, options: { shouldCreateUser: false, emailRedirectTo: callbacks.existingUser } })
  return !magicLink.error
}

export async function revokeUndeliveredInvitation(markDeliveryFailed: () => Promise<InvitationCleanupResult>) {
  const result = await markDeliveryFailed()
  return !result.error
}

/** Delivery is intentionally opaque: pending/reused requests are accepted, not claimed sent. */
export function invitationAcceptedResponse() {
  return { data: { accepted: true } }
}
