# Authentication

Admin sessions and passkeys, subscriber magic links, API tokens.

## Authentication
- **Admin**: session-based (signed cookie, 14-day expiry). The `Authentication` concern owns cookie → `Session` resumption (`resume_session`, memoized via a `Current.session` short-circuit) and is included once on `ApplicationController`, so both admin (`current_user`) and identity (`IdentityAuthentication#current_identity`) lookups share a single `sessions` query per request.
- **Admin Passkeys**: optional WebAuthn/passkey sign-in alongside password. Configured via `WEBAUTHN_ORIGIN` and `WEBAUTHN_RP_ID` env vars. Managed at `/admin/passkeys`.
- **Subscribers**: passwordless magic-link (15-minute token expiry). The emailed link carries `Subscriber#sign_in_token`, a signed `generates_token_for(:sign_in)` token read by `Subscriber.find_by_sign_in_token`; the `auth_token` column only holds the value that makes it single-use, so never put the column itself in a link. `Subscriber.subscribe_or_sign_in!` uses `assign_auth_token` before a new subscriber's first save so signup writes the row once; `generate_auth_token!` assigns, saves and returns the sign-in token.
- **Rate limits**: password sign-in (10 per 3 minutes per IP), passkey sign-in (20) and subscribing, which mails a sign-in link (30 per IP, and 5 per 15 minutes per address).
- **MCP/API**: Bearer token (`prose_`-prefixed, SHA256 digest stored)
