import { promises as fs } from 'node:fs'
import { dashboardApi } from '@/lib/dashboard-api'
import { env } from '@/lib/env'

export type Probe = { label: string; state: 'Healthy' | 'Unavailable' | 'Unknown'; detail: string }
type RuntimeState = { state: string; exit_code: number | null; oom_killed: boolean; restart_count: number | null; error_present: boolean }
type HostSnapshot = { schema_version: 1; collected_at: string; status: 'ok' | 'degraded'; caroline: RuntimeState; dashboard?: RuntimeState; telegram: { state: string }; backup: { state: string; latest_archive: string | null; age_seconds: number | null }; disk: { used_percent: number | null; available_bytes: number; total_bytes: number }; memory: { used_bytes: number; total_bytes: number } }

async function fetchProbe(url: string | undefined, label: string, authenticated = false, requireDetailed = false): Promise<Probe> {
  if (!url) return { label, state: 'Unavailable', detail: 'Not configured' }
  try { const headers = authenticated && env.hermesKey ? { Authorization: `Bearer ${env.hermesKey}` } : undefined; const res = await fetch(url, { cache: 'no-store', headers, signal: AbortSignal.timeout(3_000) }); if (!res.ok) return { label, state: 'Unavailable', detail: `HTTP ${res.status}` }; if (!requireDetailed) return { label, state: 'Healthy', detail: 'Responding' }; const body = await res.json() as { status?: string; readiness?: { status?: string; checks?: Record<string, { status?: string }> } }; const checks = body.readiness?.checks; const ready = body.status === 'ok' && body.readiness?.status === 'ok' && checks && Object.values(checks).length > 0 && Object.values(checks).every((value) => value?.status === 'ok'); return { label, state: ready ? 'Healthy' : 'Unavailable', detail: ready ? 'All readiness checks are OK' : 'Readiness checks are not OK' } }
  catch { return { label, state: 'Unavailable', detail: 'No response' } }
}

export async function systemHealth(): Promise<Probe[]> {
  const [hermes, supabase, publicGateway, snapshot] = await Promise.all([
    fetchProbe(env.hermesUrl ? new URL('/health/detailed', env.hermesUrl).toString() : undefined, 'Hermes', true, true),
    dashboardApi.rpc('get_dashboard_summary').then((r) => ({ label: 'Supabase', state: r.error ? 'Unavailable' : 'Healthy', detail: r.error ? 'Query unavailable' : 'Authenticated health query completed' } as Probe)),
    fetchProbe(env.appUrl, 'Caddy / HTTPS'),
    hostProbes(),
  ])
  const dashboard = snapshot.find((probe) => probe.label === 'Dashboard') ?? await fetchProbe(env.appUrl, 'Dashboard')
  return [dashboard, hermes, supabase, publicGateway, ...snapshot.filter((probe) => probe.label !== 'Dashboard')]
}

async function hostProbes(): Promise<Probe[]> {
  if (!env.healthSnapshotPath) return ['Caroline container', 'Telegram', 'Backups', 'Disk', 'Memory', 'Recent application failures'].map((label) => ({ label, state: 'Unknown', detail: 'No collector snapshot configured' }))
  try {
    const snapshot = JSON.parse(await fs.readFile(env.healthSnapshotPath, 'utf8')) as Partial<HostSnapshot>
    if (snapshot.schema_version !== 1 || typeof snapshot.collected_at !== 'string' || !snapshot.caroline || !snapshot.telegram || !snapshot.backup || !snapshot.disk || !snapshot.memory) throw new Error('snapshot_incomplete')
    const age = Date.now() - Date.parse(snapshot.collected_at)
    if (!Number.isFinite(age) || age < 0 || age > 15 * 60_000) return ['Caroline container', 'Telegram', 'Backups', 'Disk', 'Memory', 'Recent application failures'].map((label) => ({ label, state: 'Unavailable', detail: 'Snapshot is stale' }))
    const runtimeProbe = (label: string, runtime: RuntimeState): Probe => ({ label, state: runtime.state === 'running' && runtime.oom_killed === false && runtime.error_present === false ? 'Healthy' : 'Unavailable', detail: runtime.error_present ? `${runtime.state}; application error reported` : `${runtime.state}; exit ${runtime.exit_code ?? 'unknown'}; restarts ${runtime.restart_count ?? 'unknown'}` })
    return [
      ...(snapshot.dashboard ? [runtimeProbe('Dashboard', snapshot.dashboard)] : []),
      { label: 'Caroline container', state: snapshot.caroline.state === 'running' && snapshot.caroline.oom_killed === false ? 'Healthy' : 'Unavailable', detail: snapshot.caroline.state },
      { label: 'Telegram', state: snapshot.telegram.state === 'connected' ? 'Healthy' : 'Unavailable', detail: snapshot.telegram.state },
      { label: 'Backups', state: snapshot.backup.state === 'fresh' && typeof snapshot.backup.age_seconds === 'number' && snapshot.backup.age_seconds >= 0 && snapshot.backup.age_seconds <= 36 * 60 * 60 ? 'Healthy' : 'Unavailable', detail: snapshot.backup.latest_archive ?? 'No backup reported' },
      { label: 'Disk', state: typeof snapshot.disk.used_percent === 'number' && snapshot.disk.used_percent >= 0 && snapshot.disk.used_percent < 90 ? 'Healthy' : 'Unavailable', detail: snapshot.disk.used_percent === null ? 'Usage unavailable' : `${snapshot.disk.used_percent}% used` },
      { label: 'Memory', state: Number.isFinite(snapshot.memory.used_bytes) && Number.isFinite(snapshot.memory.total_bytes) && snapshot.memory.used_bytes >= 0 && snapshot.memory.total_bytes > 0 && snapshot.memory.used_bytes / snapshot.memory.total_bytes < .9 ? 'Healthy' : 'Unavailable', detail: `${Math.round(snapshot.memory.used_bytes / snapshot.memory.total_bytes * 100)}% used` },
      { label: 'Recent application failures', state: snapshot.caroline.error_present === false && snapshot.caroline.oom_killed === false && snapshot.dashboard?.error_present !== true && snapshot.dashboard?.oom_killed !== true ? 'Healthy' : 'Unavailable', detail: snapshot.dashboard?.error_present || snapshot.dashboard?.oom_killed ? `Dashboard: ${snapshot.dashboard.state}; exit ${snapshot.dashboard.exit_code ?? 'unknown'}; restarts ${snapshot.dashboard.restart_count ?? 'unknown'}` : snapshot.caroline.error_present ? 'Caroline container error reported' : `Caroline: exit ${snapshot.caroline.exit_code ?? 'unknown'}; restarts ${snapshot.caroline.restart_count ?? 'unknown'}` },
    ]
  } catch { return ['Caroline container', 'Telegram', 'Backups', 'Disk', 'Memory', 'Recent application failures'].map((label) => ({ label, state: 'Unavailable', detail: 'Snapshot unreadable or malformed' })) }
}
