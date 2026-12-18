import {
  isMobileAppState,
  isPkceS256Challenge,
  mobileAppRedirectUrl,
  readBearerToken,
} from '../../../shared/accounts/mobile-sign-in.ts'

describe('mobile sign in', () => {
  it('reads the token of a bearer authorization header only', () => {
    expect(readBearerToken('Bearer kairos_abc')).toBe('kairos_abc')
    expect(readBearerToken('bearer kairos_abc')).toBe('kairos_abc')
    expect(readBearerToken('Basic a2Fpcm9z')).toBeNull()
    expect(readBearerToken('Bearer ')).toBeNull()
    expect(readBearerToken(undefined)).toBeNull()
  })

  it('accepts only base64url S256 challenges and app states', () => {
    expect(isPkceS256Challenge('E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM')).toBe(true)
    expect(isPkceS256Challenge('too-short')).toBe(false)
    expect(isPkceS256Challenge('E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw+cM')).toBe(false)
    expect(isMobileAppState('a-random-app-state-1234')).toBe(true)
    expect(isMobileAppState('short')).toBe(false)
    expect(isMobileAppState(['a-random-app-state-1234'])).toBe(false)
  })

  it('sends the app back through its own scheme with the code or the failure and the app state', () => {
    expect(mobileAppRedirectUrl('a-random-app-state-1234', { code: 'grant-code' }))
      .toBe('fr.novawa.kairos://auth/novawa?code=grant-code&state=a-random-app-state-1234')
    expect(mobileAppRedirectUrl('a-random-app-state-1234', { error: 'echec' }))
      .toBe('fr.novawa.kairos://auth/novawa?error=echec&state=a-random-app-state-1234')
  })
})
