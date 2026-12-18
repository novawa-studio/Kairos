export default defineEventHandler(async (event) => {
  const newAccount = await readBodyOr422(event, acceptInvitationBodySchema)
  const invitedUser = await acceptInvitationOfRequest(event, newAccount)
  await setUserSession(event, { user: invitedUser })
  return invitedUser
})
