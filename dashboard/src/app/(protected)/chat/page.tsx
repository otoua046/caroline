import { ChatPanel } from '@/components/chat-panel'
import { dashboardApi } from '@/lib/dashboard-api'
export default async function Page() { const [organizations, matters, documents] = await Promise.all([dashboardApi.organizations(), dashboardApi.matters(), dashboardApi.documents()]); const person = organizations[0]; return <main className="chat-page"><h1 className="sr-only">Chat with Caroline</h1><ChatPanel organizations={organizations} matters={matters} documents={documents} userName={person?.actor_display_name ?? person?.actor_email?.split('@')[0] ?? 'You'} /></main> }
