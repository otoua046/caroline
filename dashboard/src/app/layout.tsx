import type { Metadata } from 'next'
import './globals.css'

export const metadata: Metadata = { title: 'Caroline', description: 'Legal operations dashboard', icons: { icon: '/brand/caroline-mark.png', shortcut: '/brand/caroline-mark.png', apple: '/brand/caroline-mark.png' } }

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return <html lang="en"><body>{children}</body></html>
}
