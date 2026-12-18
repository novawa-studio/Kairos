import type { H3Event } from 'h3'
import { z } from 'zod'
import type { SessionUser } from '../domain/accounts/accounts-service.ts'
import { findUserOfMobileAccessToken, issueMobileAccessToken } from '../domain/accounts/mobile-access-tokens.ts'
import { defaultMobileDeviceName, readBearerToken } from '../../shared/accounts/mobile-sign-in.ts'

const mobileSessionUserByEvent = new WeakMap<H3Event, Promise<SessionUser | null>>()

export const mobileDeviceNameSchema = z.string().trim().min(1).max(100).optional()

export type MobileSignIn = {
  token: string
  user: SessionUser
}

export const readMobileAccessToken = (event: H3Event): string | null =>
  readBearerToken(getRequestHeader(event, 'authorization'))

export const findMobileSessionUser = async (event: H3Event): Promise<SessionUser | null> => {
  const mobileAccessToken = readMobileAccessToken(event)
  if (mobileAccessToken === null) {
    return null
  }
  const knownSessionUser = mobileSessionUserByEvent.get(event)
  if (knownSessionUser) {
    return knownSessionUser
  }
  const sessionUser = useDatabase().then(database => findUserOfMobileAccessToken(database, mobileAccessToken, Date.now()))
  mobileSessionUserByEvent.set(event, sessionUser)
  return sessionUser
}

export const signInOnMobile = async (sessionUser: SessionUser, deviceName: string | undefined): Promise<MobileSignIn> => ({
  token: await issueMobileAccessToken(await useDatabase(), sessionUser.id, deviceName ?? defaultMobileDeviceName, Date.now()),
  user: sessionUser,
})
