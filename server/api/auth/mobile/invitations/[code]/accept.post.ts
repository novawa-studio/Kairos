export default defineEventHandler(async (event) => {
  const { deviceName, ...newAccount } = await readBodyOr422(event, acceptInvitationBodySchema.extend({ deviceName: mobileDeviceNameSchema }))
  const invitedUser = await acceptInvitationOfRequest(event, newAccount)
  return signInOnMobile(invitedUser, deviceName)
})
