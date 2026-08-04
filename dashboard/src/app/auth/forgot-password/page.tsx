import { ArrowLeft, Mail } from 'lucide-react'
import { BrandMark } from '@/components/brand-mark'

export default async function ForgotPasswordPage({ searchParams }: { searchParams: Promise<{ error?: string }> }) {
  const query = await searchParams
  return <main className="auth-page"><section className="panel auth-card"><div className="panel-head auth-card-head"><span className="brand auth-brand"><BrandMark />Caroline</span></div><div className="panel-body auth-card-body"><h1>Reset your password</h1><p className="auth-copy">Enter your account email and we’ll send recovery instructions if it is eligible.</p>{query.error === 'invalid_email' ? <p className="form-error" role="alert">Enter a valid email address.</p> : null}<form action="/api/auth/password/reset" method="post" className="auth-form"><label className="field">Email<input required name="email" type="email" autoComplete="email" inputMode="email" placeholder="name@organization.com" /></label><div className="form-actions"><button className="button auth-submit" type="submit"><Mail size={18} />Send recovery email</button></div></form><a className="auth-back" href="/login"><ArrowLeft size={16} />Back to sign in</a></div></section></main>
}
