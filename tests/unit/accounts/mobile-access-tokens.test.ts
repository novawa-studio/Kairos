import { createUser, type PasswordHasher } from '../../../server/domain/accounts/accounts-service.ts'
import {
  findUserOfMobileAccessToken,
  issueMobileAccessToken,
  revokeMobileAccessToken,
} from '../../../server/domain/accounts/mobile-access-tokens.ts'
import { mobileAccessTokens } from '../../../server/database/schema/index.ts'
import {
  mobileAccessTokenLifetimeMilliseconds,
  mobileAccessTokenRenewalIntervalMilliseconds,
} from '../../../shared/accounts/mobile-sign-in.ts'
import { createTestDatabase } from '../../support/create-test-database.ts'

const fakePasswordHasher: PasswordHasher = {
  hashPassword: async plainPassword => `hashed:${plainPassword}`,
  verifyPassword: async (hashedPassword, plainPassword) => hashedPassword === `hashed:${plainPassword}`,
}

const issuedAt = Date.parse('2026-12-01T10:00:00Z')

const createMember = (database: Awaited<ReturnType<typeof createTestDatabase>>) =>
  createUser(database, { email: 'member@example.com', displayName: 'Member', password: 'long-enough-password', isAdmin: false }, fakePasswordHasher)

describe('mobile access tokens', () => {
  it('finds the owner of a freshly issued token and never stores the token itself', async () => {
    const database = await createTestDatabase()
    const member = await createMember(database)

    const mobileAccessToken = await issueMobileAccessToken(database, member.id, 'Pixel 9', issuedAt)

    expect(mobileAccessToken).toMatch(/^kairos_[\w-]{43}$/)
    expect(await findUserOfMobileAccessToken(database, mobileAccessToken, issuedAt + 1000)).toEqual(member)
    const [storedToken] = await database.select().from(mobileAccessTokens)
    expect(storedToken?.tokenHash).not.toContain(mobileAccessToken)
    expect(storedToken?.deviceName).toBe('Pixel 9')
  })

  it('finds nobody for an unknown token', async () => {
    const database = await createTestDatabase()

    expect(await findUserOfMobileAccessToken(database, 'kairos_unknown', issuedAt)).toBeNull()
  })

  it('refuses a token unused for longer than its lifetime', async () => {
    const database = await createTestDatabase()
    const member = await createMember(database)
    const mobileAccessToken = await issueMobileAccessToken(database, member.id, 'Pixel 9', issuedAt)

    expect(await findUserOfMobileAccessToken(database, mobileAccessToken, issuedAt + mobileAccessTokenLifetimeMilliseconds)).toBeNull()
  })

  it('extends the lifetime of a token used again after a day', async () => {
    const database = await createTestDatabase()
    const member = await createMember(database)
    const mobileAccessToken = await issueMobileAccessToken(database, member.id, 'Pixel 9', issuedAt)
    const usedAgainAt = issuedAt + mobileAccessTokenRenewalIntervalMilliseconds

    await findUserOfMobileAccessToken(database, mobileAccessToken, usedAgainAt)

    expect(await findUserOfMobileAccessToken(database, mobileAccessToken, issuedAt + mobileAccessTokenLifetimeMilliseconds)).toEqual(member)
  })

  it('forgets a revoked token', async () => {
    const database = await createTestDatabase()
    const member = await createMember(database)
    const mobileAccessToken = await issueMobileAccessToken(database, member.id, 'Pixel 9', issuedAt)

    await revokeMobileAccessToken(database, mobileAccessToken)

    expect(await findUserOfMobileAccessToken(database, mobileAccessToken, issuedAt)).toBeNull()
  })
})
