import { revokeMobileAccessToken } from '../../../domain/accounts/mobile-access-tokens.ts'

export default defineEventHandler(async (event) => {
  const mobileAccessToken = readMobileAccessToken(event)
  if (mobileAccessToken !== null) {
    await revokeMobileAccessToken(await useDatabase(), mobileAccessToken)
  }
  setResponseStatus(event, 204)
  return null
})
