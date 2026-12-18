import type { H3Event } from 'h3'
import { z } from 'zod'
import {
  EmailAlreadyUsedError,
  InvitationUnavailableError,
  acceptInvitation,
  minimumPasswordLength,
  type SessionUser,
} from '../domain/accounts/accounts-service'

export const acceptInvitationBodySchema = z.object({
  email: z.string().trim().pipe(z.email()),
  displayName: z.string().trim().min(1),
  password: z.string().min(minimumPasswordLength),
})

export const acceptInvitationOfRequest = async (
  event: H3Event,
  newAccount: z.infer<typeof acceptInvitationBodySchema>,
): Promise<SessionUser> => {
  const code = getRouterParam(event, 'code') ?? ''
  return acceptInvitation(await useDatabase(), code, newAccount, nitroPasswordHasher)
    .catch((failure: unknown) => {
      if (failure instanceof InvitationUnavailableError) {
        throw createError({ statusCode: 410, statusMessage: 'Invitation invalide, utilisée ou expirée' })
      }
      if (failure instanceof EmailAlreadyUsedError) {
        throw createError({ statusCode: 409, statusMessage: 'Cet email est déjà utilisé' })
      }
      throw failure
    })
}
