export const mobileAppRedirectUri = 'fr.novawa.kairos://auth/novawa'
export const mobileNovawaGrantLifetimeMilliseconds = 10 * 60 * 1000
export const mobileAccessTokenLifetimeMilliseconds = 90 * 24 * 60 * 60 * 1000
export const mobileAccessTokenRenewalIntervalMilliseconds = 24 * 60 * 60 * 1000
export const defaultMobileDeviceName = 'Android'

const pkceS256ChallengePattern = /^[\w-]{43}$/
const mobileAppStatePattern = /^[\w-]{16,128}$/

export const isPkceS256Challenge = (candidate: unknown): candidate is string =>
  typeof candidate === 'string' && pkceS256ChallengePattern.test(candidate)

export const isMobileAppState = (candidate: unknown): candidate is string =>
  typeof candidate === 'string' && mobileAppStatePattern.test(candidate)

export const mobileAppRedirectUrl = (appState: string, outcome: { code: string } | { error: string }): string => {
  const redirectQuery = new URLSearchParams({ ...outcome, state: appState })
  return `${mobileAppRedirectUri}?${redirectQuery.toString()}`
}

export const isMobileAccessTokenDueForRenewal = (lastUsedAt: Date, currentTime: number): boolean =>
  currentTime - lastUsedAt.getTime() >= mobileAccessTokenRenewalIntervalMilliseconds

export const readBearerToken = (authorizationHeader: string | undefined): string | null => {
  const bearerMatch = /^Bearer\s+(\S+)\s*$/i.exec(authorizationHeader ?? '')
  return bearerMatch?.[1] ?? null
}
