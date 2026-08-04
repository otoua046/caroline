import { KeyRound, Landmark } from 'lucide-react'
import { BrandMark } from '@/components/brand-mark'

const errors: Record<string, string> = {
  auth_required: 'Please sign in to access this workspace.',
  callback_failed: 'The sign-in link could not be verified. Request a new link.',
  invalid_credentials: 'Invalid email or password.',
}

export default async function LoginPage({ searchParams }: { searchParams: Promise<{ error?: string; sent?: string }> }) {
  const query = await searchParams
  const sent = query.sent === 'recovery'
    ? 'If this address has an account, password recovery instructions have been sent.'
    : query.sent === 'password_updated'
      ? 'Your password has been updated. Sign in with your new password.'
      : query.sent
        ? 'If this address is invited, a sign-in link has been sent.'
        : undefined
  return <main className="auth-page"><section className="panel auth-card"><div className="panel-head auth-card-head"><span className="brand auth-brand"><BrandMark />Caroline</span></div><div className="panel-body auth-card-body"><h1>Welcome to your workspace</h1><p className="auth-copy">Sign in with the email address provided by your organization.</p>{errors[query.error ?? ''] ? <p className="form-error" role="alert">{errors[query.error ?? '']}</p> : null}{sent ? <p className="form-success" role="status">{sent}</p> : null}<form action="/api/auth/password" method="post" className="auth-form"><label className="field">Email<input required name="email" type="email" autoComplete="email" inputMode="email" placeholder="name@organization.com" /></label><label className="field">Password<input required name="password" type="password" autoComplete="current-password" /></label><div className="auth-link-row"><a href="/auth/forgot-password">Forgot password?</a></div><div className="form-actions"><button className="button auth-submit" type="submit"><KeyRound size={18} />Sign in</button></div></form><details className="auth-fallback"><summary>Use a sign-in link instead</summary><p>We’ll send a secure sign-in link to your invitation email address.</p><form action="/api/auth/magic-link" method="post" className="auth-form"><label className="field">Invitation email<input required name="email" type="email" autoComplete="email" inputMode="email" placeholder="name@organization.com" /></label><div className="form-actions"><button className="button secondary auth-submit" type="submit"><Landmark size={18} />Send sign-in link</button></div></form></details></div></section></main>
}
