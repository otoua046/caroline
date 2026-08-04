import { BrandMark } from '@/components/brand-mark'
import { AuthCallbackClient } from '@/components/auth-callback-client'

export const dynamic = 'force-dynamic'

export default function AuthCallbackPage() {
  return <main className="auth-page"><section className="panel auth-card"><div className="panel-head auth-card-head"><span className="brand auth-brand"><BrandMark />Caroline</span></div><div className="panel-body auth-card-body"><AuthCallbackClient /></div></section></main>
}
