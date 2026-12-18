import type { H3Event } from 'h3'
import { isAdministrator, type SessionUser } from '../domain/accounts/accounts-service'

const authenticationRequired = () => createError({ statusCode: 401, statusMessage: 'Authentification requise' })

export const requireSessionUser = async (event: H3Event): Promise<SessionUser> => {
  if (readMobileAccessToken(event) !== null) {
    const mobileSessionUser = await findMobileSessionUser(event)
    if (!mobileSessionUser) {
      throw authenticationRequired()
    }
    return mobileSessionUser
  }
  const { user } = await getUserSession(event)
  if (!user) {
    throw authenticationRequired()
  }
  return user
}

export const requireAdminSessionUser = async (event: H3Event): Promise<SessionUser> => {
  const sessionUser = await requireSessionUser(event)
  if (!await isAdministrator(await useDatabase(), sessionUser.id)) {
    throw createError({ statusCode: 403, statusMessage: 'Réservé aux administrateurs' })
  }
  return sessionUser
}
