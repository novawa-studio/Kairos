import { z } from 'zod'
import { decideNovawaCallbackOutcome } from '../../../../../shared/accounts/novawa-sign-in.ts'
import { findUserLinkedToNovawa, linkNovawaIdentity, NovawaIdentityAlreadyLinkedError } from '../../../../domain/accounts/novawa-identities.ts'

const novawaGrantExchangeSchema = z.object({
  code: z.string().min(1),
  codeVerifier: z.string().min(43).max(128),
  deviceName: mobileDeviceNameSchema,
})

export default defineEventHandler(async (event) => {
  requireNovawaSettings(event)
  const { code, codeVerifier, deviceName } = await readBodyOr422(event, novawaGrantExchangeSchema)
  const grant = await requireMobileNovawaGrant(code, codeVerifier)
  const currentUser = readMobileAccessToken(event) === null ? null : await requireSessionUser(event)
  const database = await useDatabase()
  const linkedUser = await findUserLinkedToNovawa(database, grant.novawaSub)
  const outcome = decideNovawaCallbackOutcome(linkedUser?.id ?? null, currentUser?.id ?? null)
  if (outcome === 'ask-local-sign-in') {
    return { status: 'link-required' as const, displayName: grant.novawaDisplayName }
  }
  await consumeMobileNovawaGrantOr410(grant)
  if (outcome === 'refuse-identity-linked-elsewhere') {
    throw createError({ statusCode: 409, statusMessage: 'Ce compte Novawa est déjà lié à un autre compte Kairos.' })
  }
  if (outcome === 'link-current-user' && currentUser) {
    await linkNovawaIdentity(database, grant.novawaSub, currentUser.id).catch((linkFailure: unknown) => {
      if (linkFailure instanceof NovawaIdentityAlreadyLinkedError) {
        throw createError({ statusCode: 409, statusMessage: 'Ce compte Kairos est déjà lié à un autre compte Novawa.' })
      }
      throw linkFailure
    })
    return { status: 'linked' as const }
  }
  if (currentUser || !linkedUser) {
    return { status: 'linked' as const }
  }
  return { status: 'signed-in' as const, ...await signInOnMobile(linkedUser, deviceName) }
})
