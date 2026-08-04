import { KeyRound } from 'lucide-react'
import { redirect } from 'next/navigation'
import { BrandMark } from '@/components/brand-mark'
import { getVerifiedUser } from '@/lib/supabase/server'

export const dynamic = 'force-dynamic'

export default async function SetPasswordPage({ searchParams }: { searchParams: Promise<{ error?: string; mode?: string }> }) {
  if (!await getVerifiedUser()) redirect('/login?error=auth_required')
  const query = await searchParams
  const recovery = query.mode === 'recovery'
  return <main className="auth-page"><section className="panel auth-card"><div className="panel-head auth-card-head"><span className="brand auth-brand"><BrandMark />Caroline</span></div><div className="panel-body auth-card-body"><h1>{recovery ? 'Choose a new password' : 'Create your password'}</h1><p className="auth-copy">Use 12 to 128 characters. {recovery ? 'You’ll sign in again after updating it.' : 'You’ll continue to your workspace after saving it.'}</p>{query.error === 'invalid_password' ? <p className="form-error" role="alert">Enter matching passwords between 12 and 128 characters.</p> : null}<form action="/api/auth/password/update" method="post" className="auth-form"><input type="hidden" name="mode" value={recovery ? 'recovery' : 'invite'} /><label className="field">New password<input required minLength={12} maxLength={128} name="password" type="password" autoComplete="new-password" /></label><label className="field">Confirm new password<input required minLength={12} maxLength={128} name="password_confirmation" type="password" autoComplete="new-password" /></label><div className="form-actions"><button className="button auth-submit" type="submit"><KeyRound size={18} />Save password</button></div></form></div></section></main>
}
