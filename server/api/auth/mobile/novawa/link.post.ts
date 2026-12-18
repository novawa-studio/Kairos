import { z } from 'zod'
import { linkNovawaIdentity, NovawaIdentityAlreadyLinkedError } from '../../../../domain/accounts/novawa-identities.ts'

const novawaGrantLinkSchema = loginCredentialsSchema.extend({
  code: z.string().min(1),
  codeVerifier: z.string().min(43).max(128),
  deviceName: mobileDeviceNameSchema,
})

export default defineEventHandler(async (event) => {
  requireNovawaSettings(event)
  const { code, codeVerifier, email, password, deviceName } = await readBodyOr422(event, novawaGrantLinkSchema)
  const grant = await requireMobileNovawaGrant(code, codeVerifier)
  const sessionUser = await authenticateLoginAttempt(event, email, password)
  await linkNovawaIdentity(await useDatabase(), grant.novawaSub, sessionUser.id).catch((linkFailure: unknown) => {
    if (linkFailure instanceof NovawaIdentityAlreadyLinkedError) {
      throw createError({ statusCode: 409, statusMessage: 'Ce compte Kairos est déjà lié à un autre compte Novawa.' })
    }
    throw linkFailure
  })
  await consumeMobileNovawaGrantOr410(grant)
  return signInOnMobile(sessionUser, deviceName)
})
