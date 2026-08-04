export function hasActiveOrganization(organizations: Array<{ id: string }>) {
  return organizations.length > 0
}

export function invitationNeedsPasswordSetup(setupPassword: string | null) {
  return setupPassword === '1'
}

export function isRecoveryCallback(type: string | null) {
  return type === 'recovery'
}

export function callbackCompletionPayload(query: URLSearchParams, fragmentType: string | null, hasImplicitSession: boolean) {
  const invitationId = query.get('invitation_id')
  const code = query.get('code')
  return {
    ...(invitationId ? { invitation_id: invitationId } : {}),
    ...(invitationNeedsPasswordSetup(query.get('setup_password')) ? { setup_password: true } : {}),
    ...(isRecoveryCallback(fragmentType) || isRecoveryCallback(query.get('type')) ? { recovery: true } : {}),
    ...(!hasImplicitSession && code ? { code } : {}),
  }
}

export function isCallbackDestination(value: unknown): value is '/overview' | '/auth/set-password' | '/auth/set-password?mode=recovery' {
  return value === '/overview' || value === '/auth/set-password' || value === '/auth/set-password?mode=recovery'
}
