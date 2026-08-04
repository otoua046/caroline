'use client'

import { useEffect, useState } from 'react'
import { createCallbackClient } from '@/lib/supabase/browser'
import { callbackCompletionPayload, isCallbackDestination } from '@/lib/auth-callback-contract'

function fallback() {
  window.location.replace('/login?error=callback_failed')
}

export function AuthCallbackClient() {
  const [failed, setFailed] = useState(false)

  useEffect(() => {
    async function complete() {
      const query = new URLSearchParams(window.location.search)
      const fragment = new URLSearchParams(window.location.hash.startsWith('#') ? window.location.hash.slice(1) : window.location.hash)
      const accessToken = fragment.get('access_token')
      const refreshToken = fragment.get('refresh_token')
      const fragmentType = fragment.get('type')
      if (window.location.hash) window.history.replaceState(null, '', `${window.location.pathname}${window.location.search}`)
      const hasImplicitSession = Boolean(accessToken && refreshToken)
      if (hasImplicitSession) {
        try {
          const result = await createCallbackClient().auth.setSession({ access_token: accessToken!, refresh_token: refreshToken! })
          if (result.error) throw result.error
        } catch {
          setFailed(true)
          fallback()
          return
        }
      }
      try {
        const response = await fetch('/api/auth/callback/complete', {
          method: 'POST',
          credentials: 'same-origin',
          headers: { 'content-type': 'application/json' },
          body: JSON.stringify(callbackCompletionPayload(query, fragmentType, hasImplicitSession)),
        })
        const body: unknown = await response.json()
        const destination = typeof body === 'object' && body !== null && 'destination' in body ? body.destination : null
        if (!response.ok || !isCallbackDestination(destination)) throw new Error('callback_failed')
        window.location.replace(destination)
      } catch {
        setFailed(true)
        fallback()
      }
    }
    void complete()
  }, [])

  return <div className="auth-callback-status" role="status" aria-live="polite"><h1>{failed ? 'Sign-in could not be completed' : 'Finishing secure sign-in…'}</h1><p>{failed ? 'Returning you to sign in.' : 'Please wait while we verify your workspace access.'}</p></div>
}
