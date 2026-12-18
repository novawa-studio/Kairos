# CLAUDE.md

Kairos (kairos.novawa.fr): stock management and price tracking for collectible
resale. Part of the Novawa ecosystem; signs in through the Novawa portal
(OpenID Connect) as well as with local email accounts. Personal project: no
employer references, nothing paid.

## Stack

- Nuxt 4, Vue 3, Vuetify, TypeScript, Node 22.
- `nuxt-auth-utils` sessions, local passwords hashed with `@adonisjs/hash`
  (scrypt); Novawa SSO with `openid-client`.
- drizzle-orm on Postgres in production, PGlite (`pglite://.data/kairos`) by
  default in local dev. Migrations in `server/database/migrations`.
- Server code by domain under `server/domain/`, shared logic in `shared/`,
  price and identification sources in `src/`.

## Commands

```bash
npm ci
npm run dev                  # http://localhost:3000
npm run lint
npm run typecheck
npm test                     # unit then e2e (vitest projects)
npm run test:slow            # slow suite, run on demand
npm run create-admin         # first administrator account
```

CI runs typecheck and `npm test` on every pull request.

## Android app (`mobile/`)

Flutter app `fr.novawa.kairos`, Android only, OSDD layers (`lib/layers/technical`,
`lib/layers/functional`), a native client of the same `/api` routes. It signs in
with a bearer token instead of the session cookie: `POST /api/auth/mobile/login`,
`/api/auth/mobile/invitations/:code/accept`, and Novawa through the server
(`/auth/novawa/login?client=mobile&challenge=…&appState=…` in a Custom Tab, back
to `fr.novawa.kairos://auth/novawa?code=…`, then `/api/auth/mobile/novawa/exchange`
or `/link` with the PKCE verifier). Tokens and one-time Novawa grants are stored
hashed (`mobile_access_tokens`, `mobile_novawa_grants`); `requireSessionUser`
accepts either credential and never falls back to the cookie when a bearer is sent.

```bash
cd mobile
flutter pub get
flutter run                                   # against kairos.novawa.fr
flutter run --dart-define=KAIROS_SERVER_URL=http://10.0.2.2:3000
flutter analyze
flutter test
tool/build_release.sh                         # signed APK + AAB, needs android/key.properties
```

The signing key lives outside the repo (`~/.kairos-signing/`) and must never be
replaced. `mobile.yml` runs analyze and tests on pull requests; on `main`, a new
`version:` in `pubspec.yaml` (also the `defaultValue` in
`lib/layers/technical/AppShell/app_version.dart`) builds the signed packages and
publishes the `mobile-v<version>` release, once the `KEYSTORE_BASE64` and
`KEYSTORE_PASSWORD` secrets are set.

## Novawa sign-in

Enabled only when `NUXT_NOVAWA_ISSUER`, `NUXT_NOVAWA_CLIENT_ID` and
`NUXT_NOVAWA_CLIENT_SECRET` are all set. Accounts are linked through the
`novawa_identities` table by `sub`, never by email. Code lives in
`server/routes/auth/novawa/`, `server/api/auth/novawa/` and
`shared/accounts/novawa-sign-in.ts`.

## Deploy

Self-hosted on the shared OVH VPS: see
`docs/hebergement/installer-kairos-sur-un-vps-ovh.md`. `deploy/compose.yml`
(project `kairos`) owns the Caddy container that terminates TLS for every
Novawa domain and the `kairos_default` network the other apps join.
`deploy/deploy.sh` deploys `origin/main` and rolls back if unhealthy.
Migrations stay additive. Secrets live only in `deploy/.env` on the VPS.

## Git

- Branch from `main` (`feature/…`, `fix/…`, `docs/…`), open a PR to `main`;
  never push to `main`.
- Commit message: one English sentence. Commit with the noreply identity.
