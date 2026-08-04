import type { Metadata } from 'next'
import './globals.css'

export const metadata: Metadata = { title: 'Caroline', description: 'Legal operations dashboard', icons: { icon: '/brand/caroline-mark.png', shortcut: '/brand/caroline-mark.png', apple: '/brand/caroline-mark.png' } }

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return <html lang="en" data-theme="light" suppressHydrationWarning><head><script dangerouslySetInnerHTML={{ __html: `(function(){try{var t=localStorage.getItem('caroline-theme');if(!t&&window.matchMedia('(prefers-color-scheme: dark)').matches)t='dark';document.documentElement.dataset.theme=t||'light'}catch(e){}})()` }} /></head><body>{children}</body></html>
}
