import { createHash, randomBytes } from 'node:crypto'
import { startEndToEndServer, fetch } from '../support/end-to-end-server.ts'
import { logIn, seedAccounts } from '../support/end-to-end-accounts.ts'
import { startFakeNovawaProvider, type FakeNovawaIdentity } from '../support/fake-novawa-provider.ts'

const novawaClientId = 'kairos'
const novawaClientSecret = 'kairos-client-secret'
const novawaVariableNames = ['NUXT_NOVAWA_ISSUER', 'NUXT_NOVAWA_CLIENT_ID', 'NUXT_NOVAWA_CLIENT_SECRET'] as const

const firstMemberEmail = 'first@example.com'
const firstMemberPassword = 'first-member-password'
const secondMemberEmail = 'second@example.com'
const secondMemberPassword = 'second-member-password'
const administratorEmail = 'admin@example.com'
const administratorPassword = 'administrator-password'

const firstNovawaIdentity: FakeNovawaIdentity = { sub: 'novawa-first', name: 'Première Personne', email: firstMemberEmail }
const secondNovawaIdentity: FakeNovawaIdentity = { sub: 'novawa-second', name: 'Deuxième Personne', email: secondMemberEmail }

type MobileSignIn = { token: string, user: { email: string } }

const postJson = (path: string, body: unknown, mobileAccessToken?: string): Promise<Response> =>
  fetch(path, {
    method: 'POST',
    body: JSON.stringify(body),
    headers: {
      'content-type': 'application/json',
      ...(mobileAccessToken ? { authorization: `Bearer ${mobileAccessToken}` } : {}),
    },
  })

const getWithToken = (path: string, mobileAccessToken: string): Promise<Response> =>
  fetch(path, { headers: { authorization: `Bearer ${mobileAccessToken}` } })

const signInOnMobile = async (email: string, password: string): Promise<MobileSignIn> => {
  const response = await postJson('/api/auth/mobile/login', { email, password, deviceName: 'Pixel 9' })
  expect(response.status).toBe(200)
  return response.json()
}

const createMobilePkce = () => {
  const codeVerifier = randomBytes(32).toString('base64url')
  return {
    codeVerifier,
    codeChallenge: createHash('sha256').update(codeVerifier).digest('base64url'),
    appState: randomBytes(16).toString('base64url'),
  }
}

const createBrowser = () => {
  const cookies = new Map<string, string>()
  const request = async (path: string): Promise<Response> => {
    const headers = new Headers()
    if (cookies.size > 0) {
      headers.set('cookie', [...cookies].map(([cookieName, cookieValue]) => `${cookieName}=${cookieValue}`).join('; '))
    }
    const response = await fetch(path, { headers, redirect: 'manual' })
    for (const setCookie of response.headers.getSetCookie()) {
      const [nameAndValue = ''] = setCookie.split(';')
      const separatorIndex = nameAndValue.indexOf('=')
      cookies.set(nameAndValue.slice(0, separatorIndex).trim(), nameAndValue.slice(separatorIndex + 1).trim())
    }
    return response
  }
  return { request }
}

const locationOf = (response: Response): string => {
  expect(response.status).toBeGreaterThanOrEqual(300)
  expect(response.status).toBeLessThan(400)
  return response.headers.get('location') ?? ''
}

describe('mobile authentication', async () => {
  const previousNovawaVariables = novawaVariableNames.map(variableName => process.env[variableName])
  const novawaProvider = await startFakeNovawaProvider(novawaClientId, novawaClientSecret)
  process.env.NUXT_NOVAWA_ISSUER = novawaProvider.issuer()
  process.env.NUXT_NOVAWA_CLIENT_ID = novawaClientId
  process.env.NUXT_NOVAWA_CLIENT_SECRET = novawaClientSecret
  const databaseUrl = await seedAccounts([
    { email: firstMemberEmail, displayName: 'First', password: firstMemberPassword, isAdmin: false },
    { email: secondMemberEmail, displayName: 'Second', password: secondMemberPassword, isAdmin: false },
    { email: administratorEmail, displayName: 'Admin', password: administratorPassword, isAdmin: true },
  ])
  await startEndToEndServer(databaseUrl)
  afterAll(() => {
    novawaVariableNames.forEach((variableName, variableIndex) => {
      const previousValue = previousNovawaVariables[variableIndex]
      if (previousValue === undefined) Reflect.deleteProperty(process.env, variableName)
      else process.env[variableName] = previousValue
    })
  })

  const approveOnMobile = async (identity: FakeNovawaIdentity, mobilePkce = createMobilePkce()) => {
    const browser = createBrowser()
    const startQuery = new URLSearchParams({ client: 'mobile', challenge: mobilePkce.codeChallenge, appState: mobilePkce.appState })
    const authorizationUrl = locationOf(await browser.request(`/auth/novawa/login?${startQuery.toString()}`))
    const appRedirect = new URL(locationOf(await browser.request(novawaProvider.approve(authorizationUrl, identity))))
    return { appRedirect, ...mobilePkce }
  }

  it('tells the app that Novawa sign in is available without a session', async () => {
    expect(await (await fetch('/api/auth/sign-in-options')).json()).toEqual({ novawa: true })
  })

  it('issues a bearer token for the Kairos credentials that opens every API route', async () => {
    const { token, user } = await signInOnMobile(firstMemberEmail, firstMemberPassword)

    expect(user.email).toBe(firstMemberEmail)
    expect((await (await getWithToken('/api/auth/me', token)).json()).email).toBe(firstMemberEmail)
    const createdLocation = await postJson('/api/locations', { label: 'Étagère mobile' }, token)
    expect(createdLocation.status).toBeLessThan(300)
    expect(JSON.stringify(await (await getWithToken('/api/locations', token)).json())).toContain('Étagère mobile')
  })

  it('answers 401 on a wrong password and on an unknown token, without setting a cookie', async () => {
    const wrongPassword = await postJson('/api/auth/mobile/login', { email: firstMemberEmail, password: 'not-the-password' })
    expect(wrongPassword.status).toBe(401)

    const unknownToken = await getWithToken('/api/auth/me', 'kairos_unknown')
    expect(unknownToken.status).toBe(401)
    expect(unknownToken.headers.getSetCookie()).toEqual([])
  })

  it('never falls back to the session cookie when a bearer token is sent', async () => {
    const sessionCookie = await logIn(firstMemberEmail, firstMemberPassword)

    const response = await fetch('/api/auth/me', { headers: { cookie: sessionCookie, authorization: 'Bearer kairos_unknown' } })

    expect(response.status).toBe(401)
  })

  it('revokes the token on sign out', async () => {
    const { token } = await signInOnMobile(firstMemberEmail, firstMemberPassword)

    expect((await postJson('/api/auth/mobile/logout', {}, token)).status).toBe(204)
    expect((await getWithToken('/api/auth/me', token)).status).toBe(401)
  })

  it('creates the invited account and signs it in on mobile', async () => {
    const administrator = await signInOnMobile(administratorEmail, administratorPassword)
    const { code } = await (await postJson('/api/invitations', {}, administrator.token)).json()

    const acceptance = await postJson(`/api/auth/mobile/invitations/${code}/accept`, {
      email: 'invited@example.com',
      displayName: 'Invited',
      password: 'invited-member-password',
    })

    expect(acceptance.status).toBe(200)
    const { token } = await acceptance.json() as MobileSignIn
    expect((await (await getWithToken('/api/auth/me', token)).json()).email).toBe('invited@example.com')
  })

  it('sends the browser back to the app with a one-time code and the app state', async () => {
    const { appRedirect, appState } = await approveOnMobile(firstNovawaIdentity)

    expect(`${appRedirect.protocol}//${appRedirect.host}${appRedirect.pathname}`).toBe('fr.novawa.kairos://auth/novawa')
    expect(appRedirect.searchParams.get('state')).toBe(appState)
    expect(appRedirect.searchParams.get('code')).toBeTruthy()
  })

  it('refuses a mobile start without a valid PKCE challenge', async () => {
    const response = await fetch('/auth/novawa/login?client=mobile&challenge=short&appState=a-random-app-state-1234', { redirect: 'manual' })

    expect(response.status).toBe(400)
  })

  it('asks for the Kairos password before linking an unknown Novawa identity, then signs in directly', async () => {
    const { appRedirect, codeVerifier } = await approveOnMobile(firstNovawaIdentity)
    const code = appRedirect.searchParams.get('code')

    const forgedVerifier = await postJson('/api/auth/mobile/novawa/exchange', { code, codeVerifier: `${codeVerifier}x` })
    expect(forgedVerifier.status).toBe(410)

    const exchange = await postJson('/api/auth/mobile/novawa/exchange', { code, codeVerifier })
    expect(await exchange.json()).toEqual({ status: 'link-required', displayName: 'Première Personne' })

    const wrongPassword = await postJson('/api/auth/mobile/novawa/link', { code, codeVerifier, email: firstMemberEmail, password: 'not-the-password' })
    expect(wrongPassword.status).toBe(401)

    const link = await postJson('/api/auth/mobile/novawa/link', { code, codeVerifier, email: firstMemberEmail, password: firstMemberPassword })
    expect(link.status).toBe(200)
    expect(((await link.json()) as MobileSignIn).user.email).toBe(firstMemberEmail)

    const reusedCode = await postJson('/api/auth/mobile/novawa/link', { code, codeVerifier, email: firstMemberEmail, password: firstMemberPassword })
    expect(reusedCode.status).toBe(410)

    const nextSignIn = await approveOnMobile(firstNovawaIdentity)
    const signedIn = await postJson('/api/auth/mobile/novawa/exchange', {
      code: nextSignIn.appRedirect.searchParams.get('code'),
      codeVerifier: nextSignIn.codeVerifier,
    })
    const signedInBody = await signedIn.json()
    expect(signedInBody.status).toBe('signed-in')
    expect((await (await getWithToken('/api/auth/me', signedInBody.token)).json()).email).toBe(firstMemberEmail)
  })

  it('links a Novawa identity to the member signed in on mobile, and refuses one linked to someone else', async () => {
    const { token } = await signInOnMobile(secondMemberEmail, secondMemberPassword)
    const ownIdentity = await approveOnMobile(secondNovawaIdentity)

    const linked = await postJson('/api/auth/mobile/novawa/exchange', {
      code: ownIdentity.appRedirect.searchParams.get('code'),
      codeVerifier: ownIdentity.codeVerifier,
    }, token)
    expect(await linked.json()).toEqual({ status: 'linked' })
    expect((await (await getWithToken('/api/auth/novawa/identity', token)).json()).linkedAt).toBeTruthy()

    const othersIdentity = await approveOnMobile(firstNovawaIdentity)
    const refused = await postJson('/api/auth/mobile/novawa/exchange', {
      code: othersIdentity.appRedirect.searchParams.get('code'),
      codeVerifier: othersIdentity.codeVerifier,
    }, token)
    expect(refused.status).toBe(409)
  })
})
