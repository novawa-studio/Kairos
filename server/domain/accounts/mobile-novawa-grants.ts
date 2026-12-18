import { createHash, randomBytes } from 'node:crypto'
import { and, eq, gt, lt } from 'drizzle-orm'
import type { KairosDatabase } from '../../database/open-database.ts'
import { mobileNovawaGrants } from '../../database/schema/index.ts'
import { mobileNovawaGrantLifetimeMilliseconds } from '../../../shared/accounts/mobile-sign-in.ts'
import { hashSecretCode } from './mobile-access-tokens.ts'

const grantCodeByteCount = 32

export type MobileNovawaGrant = {
  id: string
  novawaSub: string
  novawaDisplayName: string
}

export type NewMobileNovawaGrant = {
  novawaSub: string
  novawaDisplayName: string
  codeChallenge: string
}

const pkceS256ChallengeOf = (codeVerifier: string): string =>
  createHash('sha256').update(codeVerifier).digest('base64url')

export const createMobileNovawaGrant = async (
  database: KairosDatabase,
  newGrant: NewMobileNovawaGrant,
  currentTime: number,
): Promise<string> => {
  const grantCode = randomBytes(grantCodeByteCount).toString('base64url')
  await database.delete(mobileNovawaGrants).where(lt(mobileNovawaGrants.expiresAt, new Date(currentTime)))
  await database.insert(mobileNovawaGrants).values({
    ...newGrant,
    codeHash: hashSecretCode(grantCode),
    expiresAt: new Date(currentTime + mobileNovawaGrantLifetimeMilliseconds),
  })
  return grantCode
}

export const findMobileNovawaGrant = async (
  database: KairosDatabase,
  grantCode: string,
  codeVerifier: string,
  currentTime: number,
): Promise<MobileNovawaGrant | null> => {
  const [storedGrant] = await database
    .select()
    .from(mobileNovawaGrants)
    .where(and(eq(mobileNovawaGrants.codeHash, hashSecretCode(grantCode)), gt(mobileNovawaGrants.expiresAt, new Date(currentTime))))
  if (!storedGrant || storedGrant.codeChallenge !== pkceS256ChallengeOf(codeVerifier)) {
    return null
  }
  return { id: storedGrant.id, novawaSub: storedGrant.novawaSub, novawaDisplayName: storedGrant.novawaDisplayName }
}

export const consumeMobileNovawaGrant = async (database: KairosDatabase, grantId: string): Promise<boolean> => {
  const consumedGrants = await database
    .delete(mobileNovawaGrants)
    .where(eq(mobileNovawaGrants.id, grantId))
    .returning({ id: mobileNovawaGrants.id })
  return consumedGrants.length > 0
}
