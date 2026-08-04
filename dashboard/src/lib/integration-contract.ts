export type DeferredIntegration = {
  id: 'gohighlevel' | 'fireflies' | 'calendly' | 'gmail' | 'google-drive' | 'phone'
  name: string
  purpose: string
  plannedCapabilities: readonly string[]
  futureSetupRequirement: string
  status: 'Not configured'
}

export type IntegrationProviderId = DeferredIntegration['id']
export type IntegrationEntity = 'client' | 'matter' | 'consultation' | 'document' | 'activity'
export type IntegrationRunState = 'pending' | 'running' | 'succeeded' | 'failed' | 'retrying'
export type IntegrationHealthState = 'healthy' | 'degraded' | 'unavailable' | 'not_configured'

/** A reference only; actual credentials remain in authorized secret handling, never this dashboard. */
export type IntegrationSecretReference = { name: string; purpose: string; source: 'managed_secret' | 'environment' }
export type IntegrationIdentityMapping = { provider: IntegrationProviderId; entity: IntegrationEntity; internalId: string; externalId: string; observedAt: string }
export type IntegrationCursor = { provider: IntegrationProviderId; scope: string; value: string | null; updatedAt: string }
export type IntegrationRun = { id: string; provider: IntegrationProviderId; operation: string; state: IntegrationRunState; cursor?: IntegrationCursor; startedAt: string; completedAt?: string; errorCode?: string }
export type IntegrationWebhook = { provider: IntegrationProviderId; eventId: string; eventType: string; receivedAt: string; payload: unknown; signature?: string }
export type IntegrationHealth = { provider: IntegrationProviderId; state: IntegrationHealthState; checkedAt: string; detail?: string }
export type IntegrationRetryPolicy = { maxAttempts: number; initialDelayMs: number; maxDelayMs: number; retryableErrorCodes: readonly string[] }

/**
 * Provider-neutral boundary for a future authorized integration. It is a type-only
 * contract: this repository registers no adapters, credentials, OAuth flows,
 * webhooks, sync workers, or scheduled jobs.
 */
export interface DeferredIntegrationAdapter {
  readonly provider: IntegrationProviderId
  readonly secretReferences: readonly IntegrationSecretReference[]
  readonly retryPolicy: IntegrationRetryPolicy
  mapIdentity(mapping: IntegrationIdentityMapping): Promise<void>
  readCursor(scope: string): Promise<IntegrationCursor | null>
  writeCursor(cursor: IntegrationCursor): Promise<void>
  startRun(operation: string, cursor?: IntegrationCursor): Promise<IntegrationRun>
  finishRun(run: IntegrationRun): Promise<void>
  handleWebhook(webhook: IntegrationWebhook): Promise<IntegrationRun>
  checkHealth(): Promise<IntegrationHealth>
  retry(run: IntegrationRun): Promise<IntegrationRun>
}

// Provider-neutral catalog only. It intentionally contains no credentials, transport,
// OAuth, webhook, sync, scheduling, or connection implementation.
export const deferredIntegrations: readonly DeferredIntegration[] = [
  { id: 'gohighlevel', name: 'GoHighLevel', purpose: 'Future CRM coordination.', plannedCapabilities: ['client and matter identifier mapping', 'authorized status synchronization'], futureSetupRequirement: 'Approved provider connection and scoped authorization.', status: 'Not configured' },
  { id: 'fireflies', name: 'Fireflies', purpose: 'Future meeting-record reference.', plannedCapabilities: ['authorized meeting reference lookup', 'matter-scoped source provenance'], futureSetupRequirement: 'Approved data scope and provider authorization.', status: 'Not configured' },
  { id: 'calendly', name: 'Calendly', purpose: 'Future consultation scheduling reference.', plannedCapabilities: ['authorized consultation status reference', 'matter-safe appointment linking'], futureSetupRequirement: 'Approved scheduling authorization and data-mapping review.', status: 'Not configured' },
  { id: 'gmail', name: 'Gmail', purpose: 'Future mailbox reference.', plannedCapabilities: ['authorized message provenance', 'matter-scoped document collection cues'], futureSetupRequirement: 'Approved OAuth scope, retention policy, and operator authorization.', status: 'Not configured' },
  { id: 'google-drive', name: 'Google Drive', purpose: 'Future document-source reference.', plannedCapabilities: ['authorized file reference mapping', 'source provenance'], futureSetupRequirement: 'Approved OAuth scope, storage policy, and access review.', status: 'Not configured' },
  { id: 'phone', name: 'Phone', purpose: 'Future telephony coordination.', plannedCapabilities: ['authorized call reference mapping', 'matter-safe activity attribution'], futureSetupRequirement: 'Approved provider, consent policy, and scoped authorization.', status: 'Not configured' },
]

// No executable provider adapter is registered while all integrations remain deferred.
export const deferredIntegrationAdapters: readonly DeferredIntegrationAdapter[] = []
