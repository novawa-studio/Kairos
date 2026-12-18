import { createHash } from 'node:crypto'
import {
  consumeMobileNovawaGrant,
  createMobileNovawaGrant,
  findMobileNovawaGrant,
} from '../../../server/domain/accounts/mobile-novawa-grants.ts'
import { mobileNovawaGrantLifetimeMilliseconds } from '../../../shared/accounts/mobile-sign-in.ts'
import { createTestDatabase } from '../../support/create-test-database.ts'

const codeVerifier = 'a-mobile-code-verifier-long-enough-for-pkce-s256-checks'
const codeChallenge = createHash('sha256').update(codeVerifier).digest('base64url')
const createdAt = Date.parse('2026-12-01T10:00:00Z')
const newGrant = { novawaSub: 'novawa-sub', novawaDisplayName: 'Première Personne', codeChallenge }

describe('mobile Novawa grants', () => {
  it('hands the Novawa identity to the holder of the code verifier', async () => {
    const database = await createTestDatabase()

    const grantCode = await createMobileNovawaGrant(database, newGrant, createdAt)

    expect(await findMobileNovawaGrant(database, grantCode, codeVerifier, createdAt + 1000)).toMatchObject({
      novawaSub: 'novawa-sub',
      novawaDisplayName: 'Première Personne',
    })
  })

  it('refuses another code verifier', async () => {
    const database = await createTestDatabase()

    const grantCode = await createMobileNovawaGrant(database, newGrant, createdAt)

    expect(await findMobileNovawaGrant(database, grantCode, `${codeVerifier}-forged`, createdAt)).toBeNull()
  })

  it('refuses an expired grant', async () => {
    const database = await createTestDatabase()

    const grantCode = await createMobileNovawaGrant(database, newGrant, createdAt)

    expect(await findMobileNovawaGrant(database, grantCode, codeVerifier, createdAt + mobileNovawaGrantLifetimeMilliseconds)).toBeNull()
  })

  it('lets a grant be consumed only once', async () => {
    const database = await createTestDatabase()
    const grantCode = await createMobileNovawaGrant(database, newGrant, createdAt)
    const grant = await findMobileNovawaGrant(database, grantCode, codeVerifier, createdAt)

    expect(await consumeMobileNovawaGrant(database, grant?.id ?? '')).toBe(true)
    expect(await consumeMobileNovawaGrant(database, grant?.id ?? '')).toBe(false)
    expect(await findMobileNovawaGrant(database, grantCode, codeVerifier, createdAt)).toBeNull()
  })
})
