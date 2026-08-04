import { act, createElement } from 'react'
import { createRoot } from 'react-dom/client'
import { JSDOM } from 'jsdom'
import { afterEach, describe, expect, it, vi } from 'vitest'
import { InvitationForm } from '@/components/invitation-form'

const dom = new JSDOM('<!doctype html><html><body></body></html>')
Object.assign(globalThis, { window: dom.window, document: dom.window.document, FormData: dom.window.FormData, HTMLElement: dom.window.HTMLElement, HTMLFormElement: dom.window.HTMLFormElement, IS_REACT_ACT_ENVIRONMENT: true })

afterEach(() => { document.body.replaceChildren(); vi.unstubAllGlobals() })

describe('InvitationForm', () => {
  it('renders generic accepted wording for an opaque successful request and never claims delivery', async () => {
    vi.stubGlobal('fetch', vi.fn().mockResolvedValue({ ok: true, json: async () => ({ data: { accepted: true } }) }))
    const mount = document.createElement('div'); document.body.append(mount); const root = createRoot(mount)
    await act(async () => { root.render(createElement(InvitationForm, { organizations: [{ id: '11111111-1111-4111-8111-111111111111', name: 'Mandall Immigration' }] })) })
    const form = mount.querySelector('form')!
    await act(async () => { form.dispatchEvent(new window.Event('submit', { bubbles: true, cancelable: true })) })
    expect(mount.textContent).toContain('Invitation accepted for delivery.')
    expect(mount.textContent).not.toMatch(/invitation sent/i)
  })
})
