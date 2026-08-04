import { HeartPulse } from 'lucide-react'
import { systemHealth } from '@/lib/health'
import { PageHeader, Panel, Status } from '@/components/ui'
export default async function Page() { const probes = await systemHealth(); return <main className="content"><PageHeader title="System health" detail="Server-side operational probes only. Missing probes are never treated as healthy." /><Panel title="Current probes"><ul className="list">{probes.map((probe) => <li className="list-row" key={probe.label}><span style={{ display: 'flex', alignItems: 'center', gap: 10 }}><HeartPulse size={19} /> <span><strong>{probe.label}</strong><br /><span>{probe.detail}</span></span></span><Status state={probe.state} /></li>)}</ul></Panel></main> }
