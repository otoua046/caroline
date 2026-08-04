import { expect, test } from '@playwright/test'

async function authenticate(page: import('@playwright/test').Page) {
  await page.context().addCookies([{ name: 'caroline_test_user', value: '1', url: 'http://127.0.0.1:3100' }])
}

test('protected routes reject unauthenticated users and callback failures return to login', async ({ page }) => {
  await page.goto('/overview')
  await expect(page).toHaveURL(/\/login\?error=auth_required/)
  await page.goto('/auth/callback')
  await expect(page).toHaveURL(/\/login\?error=callback_failed/)
})

test('empty dashboard pages and navigation work at desktop and mobile sizes', async ({ page }) => {
  await authenticate(page)
  const targets: Array<[string, string, string]> = [
    ['/overview', 'Overview', '../design/screenshots/overview-desktop.png'], ['/clients', 'Clients', '../design/screenshots/clients-desktop.png'], ['/matters/11111111-1111-4111-8111-111111111111?tab=Overview', 'Matter workspace', '../design/screenshots/matter-workspace-desktop.png'], ['/chat', 'Chat with Caroline', '../design/screenshots/chat-desktop.png'], ['/tasks', 'Tasks & deadlines', '../design/screenshots/tasks-deadlines-desktop.png'], ['/consultations', 'Consultations', '../design/screenshots/consultations-desktop.png'], ['/documents', 'Documents', '../design/screenshots/documents-desktop.png'], ['/activity', 'Caroline activity', '../design/screenshots/caroline-activity-desktop.png'], ['/users', 'Users & access', '../design/screenshots/users-access-desktop.png'], ['/integrations', 'Integrations', '../design/screenshots/integrations-desktop.png'], ['/system-health', 'System health', '../design/screenshots/system-health-desktop.png'],
  ]
  const productionDerivedConcepts: Record<string, string> = {
    '../design/screenshots/matter-workspace-desktop.png': '../design/concepts/matter-workspace.png',
    '../design/screenshots/chat-desktop.png': '../design/concepts/chat-with-caroline.png',
    '../design/screenshots/caroline-activity-desktop.png': '../design/concepts/caroline-activity.png',
  }
  await page.setViewportSize({ width: 1586, height: 992 })
  for (const [path, heading, screenshot] of targets) {
    await page.goto(path)
    await expect(page.locator('h1', { hasText: heading })).toBeVisible()
    await expect(page.locator('.utility .header-person')).toHaveCount(0)
    await expect(page.locator('.sidebar .staff-name')).toHaveText('Oussama Touahri')
    if (path === '/chat') {
      await expect(page.locator('.sidebar .nav-link.active')).toHaveText('Chat with Caroline')
      await expect(page.locator('.sidebar .nav-link.active')).toHaveCSS('color', 'rgb(6, 21, 37)')
      await page.getByRole('button', { name: 'Toggle color theme' }).click()
      await expect(page.locator('html')).toHaveAttribute('data-theme', 'dark')
      await expect(page.locator('body')).toHaveCSS('background-color', 'rgb(6, 21, 37)')
      await expect(page.locator('.sidebar')).toHaveCSS('background-color', 'rgb(255, 255, 255)')
      await expect(page.locator('.sidebar .staff')).toHaveCSS('border-top-width', '0px')
      await page.getByLabel('Chat matter').selectOption('33333333-3333-4333-8333-333333333333')
      await page.getByLabel('Chat file context').selectOption('55555555-5555-4555-8555-555555555555')
    }
    await page.screenshot({ path: screenshot, fullPage: true })
    if (productionDerivedConcepts[screenshot]) await page.screenshot({ path: productionDerivedConcepts[screenshot], fullPage: true })
    if (path === '/chat') {
      await page.getByRole('button', { name: 'Collapse sidebar' }).click()
      await expect(page.getByRole('button', { name: 'Expand sidebar' })).toBeVisible()
      await page.getByRole('button', { name: 'Toggle color theme' }).click()
      await expect(page.locator('html')).toHaveAttribute('data-theme', 'light')
      await expect(page.locator('body')).toHaveCSS('background-color', 'rgb(255, 255, 255)')
      await expect(page.locator('.sidebar')).toHaveCSS('background-color', 'rgb(6, 21, 37)')
    }
  }
  await page.getByRole('link', { name: 'Ask Caroline' }).click()
  await expect(page).toHaveURL(/\/chat$/)
  await page.goto('/users')
  const roleSelect = page.locator('.table select[name="role_slug"]').first()
  await expect(roleSelect).toBeEnabled()
  await expect(roleSelect.locator('option[value="administrator"]')).toBeEnabled()
  await expect(roleSelect.locator('option[value="lawyer"]')).toHaveAttribute('disabled', '')
  let membershipMutation: unknown
  await page.route('**/api/mutations', async (route) => { membershipMutation = route.request().postDataJSON(); await route.fulfill({ status: 200, contentType: 'application/json', body: '{"data":null}' }) })
  await roleSelect.selectOption('administrator')
  await page.locator('.table').getByRole('button', { name: 'Save role' }).click()
  await expect(page.getByText('Membership updated.')).toBeVisible()
  expect(membershipMutation).toEqual({ action: 'update_membership', payload: { membership_id: '66666666-6666-4666-8666-666666666666', role_slug: 'administrator', status: 'active' } })
  await page.goto('/integrations'); await expect(page.getByText('Not configured', { exact: true })).toHaveCount(6)
  await page.goto('/chat')
  const sidebarAccount = page.locator('.sidebar .staff-menu')
  await expect(sidebarAccount.locator('summary')).toContainText('Oussama Touahri')
  await expect(sidebarAccount.locator('summary')).toContainText('Owner / Managing Lawyer')
  await expect(sidebarAccount.locator('summary')).not.toContainText('oussama@example.test')
  await sidebarAccount.locator('summary').click()
  await expect(sidebarAccount.getByText('oussama@example.test')).toBeVisible()
  await expect(sidebarAccount.getByRole('link', { name: 'Settings' })).toBeVisible()
  await expect(sidebarAccount.getByRole('button', { name: 'Sign out' })).toBeVisible()
  await page.route('**/api/chat', async (route) => route.fulfill({ status: 200, contentType: 'text/event-stream', body: 'data: {"choices":[{"delta":{"content":"Keyboard send confirmed."}}]}\n\ndata: [DONE]\n\n' }))
  const composer = page.getByRole('textbox', { name: 'Message Caroline' })
  await composer.fill('First line')
  await composer.press('Shift+Enter')
  await expect(composer).toHaveValue('First line\n')
  await composer.fill('Sent with Enter')
  await composer.press('Enter')
  await expect(page.locator('.message.user p')).toHaveText('Sent with Enter')
  await expect(page.locator('.message.assistant p')).toHaveText('Keyboard send confirmed.')
  await expect(composer).toHaveValue('')
  const sendAlignment = await page.locator('.chat-compose').evaluate((form) => { const formRect = form.getBoundingClientRect(); const buttonRect = form.querySelector('.send-button')!.getBoundingClientRect(); return Math.abs((formRect.top + formRect.height / 2) - (buttonRect.top + buttonRect.height / 2)) })
  expect(sendAlignment).toBeLessThanOrEqual(1)
  await page.setViewportSize({ width: 430, height: 932 }); await page.goto('/matters/11111111-1111-4111-8111-111111111111?tab=Chat'); await expect(page.locator('h1', { hasText: 'Matter workspace' })).toBeVisible(); await expect(page.getByRole('heading', { name: 'Chat with Caroline', exact: true })).toBeVisible(); await expect(page.getByRole('textbox', { name: 'Message Caroline' })).toBeVisible(); await page.screenshot({ path: '../design/screenshots/matter-chat-mobile.png', fullPage: true }); await page.getByRole('button', { name: 'Toggle color theme' }).click(); await expect(page.locator('body')).toHaveCSS('background-color', 'rgb(6, 21, 37)'); await page.getByRole('button', { name: 'Open navigation' }).click(); await expect(page.getByRole('navigation', { name: 'Primary navigation' })).toBeVisible(); await expect(page.locator('.sheet')).toHaveCSS('background-color', 'rgb(255, 255, 255)')
})

test('chat and document routes enforce public boundaries', async ({ page, request }) => {
  const noAuth = await request.post('/api/chat', { headers: { origin: 'http://127.0.0.1:3100' }, data: { message: 'test' } }); expect(noAuth.status()).toBe(401)
  const foreign = await request.post('/api/chat', { headers: { origin: 'https://elsewhere.invalid' }, data: { message: 'test' } }); expect(foreign.status()).toBe(403)
  const document = await request.post('/api/documents/11111111-1111-4111-8111-111111111111/download', { headers: { origin: 'http://127.0.0.1:3100' } }); expect(document.status()).toBe(401)
  await authenticate(page)
  await page.goto('/chat')
  const invalid = await page.evaluate(() => fetch('/api/chat', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ message: 'test', session_id: 'browser-chosen' }) }).then((response) => response.status)); expect(invalid).toBe(400)
  const unauthorized = await page.evaluate(() => fetch('/api/chat', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ message: 'test', matter_id: '11111111-1111-4111-8111-111111111111' }) }).then((response) => response.status)); expect(unauthorized).toBe(403)
  const excess = await page.evaluate(() => fetch('/api/chat', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ message: 'x'.repeat(16001) }) }).then((response) => response.status)); expect(excess).toBe(413)
})
