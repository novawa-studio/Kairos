import { consumeMobileNovawaGrant, findMobileNovawaGrant, type MobileNovawaGrant } from '../domain/accounts/mobile-novawa-grants.ts'

const expiredGrant = () => createError({ statusCode: 410, statusMessage: 'La connexion Novawa a expiré. Reconnectez-vous avec Novawa.' })

export const requireMobileNovawaGrant = async (grantCode: string, codeVerifier: string): Promise<MobileNovawaGrant> => {
  const grant = await findMobileNovawaGrant(await useDatabase(), grantCode, codeVerifier, Date.now())
  if (!grant) {
    throw expiredGrant()
  }
  return grant
}

export const consumeMobileNovawaGrantOr410 = async (grant: MobileNovawaGrant): Promise<void> => {
  if (!await consumeMobileNovawaGrant(await useDatabase(), grant.id)) {
    throw expiredGrant()
  }
}
