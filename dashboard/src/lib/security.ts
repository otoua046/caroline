import { NextRequest } from 'next/server'
import { env } from '@/lib/env'

const recentRequests = new Map<string, number[]>()
const WINDOW_MS = 60_000
const LIMIT = 12
const MAX_TRACKED_USERS = 2_000

export function sameOrigin(request: NextRequest) {
  const origin = request.headers.get('origin')
  const host = request.headers.get('host')
  if (!origin || !host) return false
  const expected = env.appUrl ? new URL(env.appUrl).origin : `${request.nextUrl.protocol}//${host}`
  return origin === expected
}

export function allowRateLimit(userId: string) {
  const now = Date.now()
  for (const [key, times] of recentRequests) {
    const fresh = times.filter((time) => now - time < WINDOW_MS)
    if (fresh.length) recentRequests.set(key, fresh); else recentRequests.delete(key)
  }
  if (!recentRequests.has(userId) && recentRequests.size >= MAX_TRACKED_USERS) return false
  const next = (recentRequests.get(userId) ?? []).filter((time) => now - time < WINDOW_MS)
  if (next.length >= LIMIT) return false
  next.push(now)
  recentRequests.set(userId, next)
  return true
}

export function safeError(message: string) {
  return message.length > 180 ? 'The request could not be completed.' : message
}

async function readBoundedBody(request: Request, limit: number) {
  const declared = Number(request.headers.get('content-length') ?? '0')
  if (!Number.isFinite(declared) || declared > limit) throw new Error('body_too_large')
  const reader = request.body?.getReader()
  if (!reader) throw new Error('invalid_body')
  let total = 0; const chunks: Uint8Array[] = []
  while (true) { const result = await reader.read(); if (result.done) break; total += result.value.byteLength; if (total > limit) { await reader.cancel(); throw new Error('body_too_large') }; chunks.push(result.value) }
  const combined = new Uint8Array(total); let offset = 0; for (const chunk of chunks) { combined.set(chunk, offset); offset += chunk.byteLength }
  return new TextDecoder().decode(combined)
}

export async function readBoundedJson(request: Request, limit: number): Promise<unknown> {
  return JSON.parse(await readBoundedBody(request, limit))
}

/** HTML auth forms are deliberately URL-encoded and size-bounded before parsing. */
export async function readBoundedForm(request: Request, limit: number) {
  const contentType = request.headers.get('content-type') ?? ''
  if (!contentType.startsWith('application/x-www-form-urlencoded')) throw new Error('invalid_body')
  return new URLSearchParams(await readBoundedBody(request, limit))
}
