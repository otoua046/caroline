import { Settings } from 'lucide-react'
import { EmptyState, PageHeader, Panel } from '@/components/ui'
export default function Page() { return <main className="content"><PageHeader title="Settings" detail="Workspace settings are limited to authorized operations." /><Panel title="Workspace settings"><EmptyState icon={Settings} title="No settings available" detail="Available settings will appear here when they are configured." /></Panel></main> }
