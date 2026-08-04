import { NextRequest, NextResponse } from 'next/server'
import { z } from 'zod'
import { dashboardApi } from '@/lib/dashboard-api'
import { sameOrigin } from '@/lib/security'
import { createClient, getVerifiedUser } from '@/lib/supabase/server'

export async function POST(request: NextRequest, { params }: { params: Promise<{ id: string }> }) {
  if (!sameOrigin(request)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 })
  if (!await getVerifiedUser()) return NextResponse.json({ error: 'Authentication is required.' }, { status: 401 })
  const id = z.string().uuid().safeParse((await params).id)
  if (!id.success) return NextResponse.json({ error: 'Invalid document.' }, { status: 400 })
  const manifest = await dashboardApi.rpc('get_document_download_manifest', { p_document_id: id.data })
  const row = z.object({ id: z.literal(id.data), storage_path: z.string().min(1), bucket: z.string().min(1) }).strict().safeParse(manifest.data)
  if (manifest.error || !row.success) return NextResponse.json({ error: 'Document access is not authorized.' }, { status: 403 })
  const client = await createClient()
  if (!client) return NextResponse.json({ error: 'Storage is unavailable.' }, { status: 503 })
  const signed = await client.storage.from(row.data.bucket).createSignedUrl(row.data.storage_path, 60)
  if (signed.error || !signed.data.signedUrl) return NextResponse.json({ error: 'A download link could not be created.' }, { status: 503 })
  return NextResponse.json({ url: signed.data.signedUrl })
}
