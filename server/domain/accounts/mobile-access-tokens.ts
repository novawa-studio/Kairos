import { createHash, randomBytes } from 'node:crypto'
import { and, eq, gt, lt } from 'drizzle-orm'
import type { KairosDatabase } from '../../database/open-database.ts'
import { mobileAccessTokens, users } from '../../database/schema/index.ts'
import {
  isMobileAccessTokenDueForRenewal,
  mobileAccessTokenLifetimeMilliseconds,
} from '../../../shared/accounts/mobile-sign-in.ts'
import type { SessionUser } from './accounts-service.ts'

const mobileAccessTokenPrefix = 'kairos_'
const mobileAccessTokenByteCount = 32
const maximumDeviceNameLength = 100

export const hashSecretCode = (secretCode: string): string =>
  createHash('sha256').update(secretCode).digest('hex')

export const issueMobileAccessToken = async (
  database: KairosDatabase,
  userId: string,
  deviceName: string,
  currentTime: number,
): Promise<string> => {
  const mobileAccessToken = `${mobileAccessTokenPrefix}${randomBytes(mobileAccessTokenByteCount).toString('base64url')}`
  await database.delete(mobileAccessTokens).where(lt(mobileAccessTokens.expiresAt, new Date(currentTime)))
  await database.insert(mobileAccessTokens).values({
    userId,
    tokenHash: hashSecretCode(mobileAccessToken),
    deviceName: deviceName.trim().slice(0, maximumDeviceNameLength),
    lastUsedAt: new Date(currentTime),
    expiresAt: new Date(currentTime + mobileAccessTokenLifetimeMilliseconds),
  })
  return mobileAccessToken
}

export const findUserOfMobileAccessToken = async (
  database: KairosDatabase,
  mobileAccessToken: string,
  currentTime: number,
): Promise<SessionUser | null> => {
  const [tokenOwner] = await database
    .select({
      tokenId: mobileAccessTokens.id,
      lastUsedAt: mobileAccessTokens.lastUsedAt,
      id: users.id,
      email: users.email,
      displayName: users.displayName,
      isAdmin: users.isAdmin,
    })
    .from(mobileAccessTokens)
    .innerJoin(users, eq(users.id, mobileAccessTokens.userId))
    .where(and(
      eq(mobileAccessTokens.tokenHash, hashSecretCode(mobileAccessToken)),
      gt(mobileAccessTokens.expiresAt, new Date(currentTime)),
    ))
  if (!tokenOwner) {
    return null
  }
  if (isMobileAccessTokenDueForRenewal(tokenOwner.lastUsedAt, currentTime)) {
    await database
      .update(mobileAccessTokens)
      .set({ lastUsedAt: new Date(currentTime), expiresAt: new Date(currentTime + mobileAccessTokenLifetimeMilliseconds) })
      .where(eq(mobileAccessTokens.id, tokenOwner.tokenId))
  }
  return { id: tokenOwner.id, email: tokenOwner.email, displayName: tokenOwner.displayName, isAdmin: tokenOwner.isAdmin }
}

export const revokeMobileAccessToken = async (database: KairosDatabase, mobileAccessToken: string): Promise<void> => {
  await database.delete(mobileAccessTokens).where(eq(mobileAccessTokens.tokenHash, hashSecretCode(mobileAccessToken)))
}
