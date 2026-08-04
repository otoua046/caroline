import { ClientWorkspace } from '@/components/dashboard-pages'
export default async function Page({ params }: { params: Promise<{ id: string }> }) { return <main className="content"><ClientWorkspace id={(await params).id} /></main> }
