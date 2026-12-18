export default defineEventHandler(async (event) => {
  const { email, password, deviceName } = await readBodyOr422(event, loginCredentialsSchema.extend({ deviceName: mobileDeviceNameSchema }))
  const sessionUser = await authenticateLoginAttempt(event, email, password)
  return signInOnMobile(sessionUser, deviceName)
})
