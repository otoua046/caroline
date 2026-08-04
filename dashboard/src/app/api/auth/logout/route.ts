import { NextRequest, NextResponse } from 'next/server'
import { env } from '@/lib/env'
import { sameOrigin } from '@/lib/security'
import { createClient } from '@/lib/supabase/server'
export async function POST(request: NextRequest) { if (sameOrigin(request)) { const client = await createClient(); await client?.auth.signOut() } return NextResponse.redirect(new URL('/login', env.appUrl ?? request.url)) }
