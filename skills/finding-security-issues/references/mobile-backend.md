# Mobile backend checks

Read with [flutter.md](flutter.md). A mobile backend has no browser in front of it: the attacker calls it with any client, replays any request the app makes and edits every field. Each section is one category of the OWASP API Security Top 10:2023: walk through all of them and note `none found` for a section with no result.

Apply the web checklist of [SKILL.md](../SKILL.md) to the server code too (injection, SSRF, deserialization, secrets, dependencies), and [symfony.md](symfony.md) when the backend is a Symfony application. Then trace what the app sends: every id, price, role, flag and URL in a request body, a query string, a header or a push token is attacker-controlled.

## API1:2023 Broken Object Level Authorization

- An endpoint, a callable function or a database query that loads an object by the id the app sends (`/lists/{id}`, `?userId=`, a document path) without checking that it belongs to the caller. Predictable ids (auto-increment, timestamps) make it worse; UUIDs do not fix it.
- Firestore and Realtime Database rules that match `{document=**}`, check only `request.auth != null`, or compare against a field the client writes (`resource.data.owner == request.auth.uid` on create, without the same check on `request.resource.data`).
- Supabase or Postgres tables reachable with the anon key and Row Level Security off, or a policy `using (true)`; storage buckets public or keyed by a guessable path.

## API2:2023 Broken Authentication

- Tokens: JWTs accepted without checking the signature, the algorithm (`none`, HS256 with a public key), the issuer, the audience or the expiry; access tokens that live for days; refresh tokens that are not rotated or not revoked on logout and password change.
- Login, OTP, password reset and magic-link endpoints without rate limiting or lockout; OTPs that are short, reusable or returned in the response; reset tokens that do not expire.
- Social and OAuth sign-in that trusts an id or an email the app sends instead of verifying the provider's ID token on the server; Firebase custom tokens minted for any uid the client asks for.
- API keys shipped in the app used as the only authentication of a privileged route.

## API3:2023 Broken Object Property Level Authorization

- Mass assignment: the server binds the whole request body to the model, so the app (or an attacker) can set `role`, `isPremium`, `ownerId`, `balance`, `verified`. Firestore rules that do not restrict `request.resource.data.diff(resource.data).affectedKeys()`.
- Excessive data exposure: responses that return whole records (password hashes, emails of other users, internal flags, other users' locations) and rely on the app to hide fields.

## API4:2023 Unrestricted Resource Consumption

- No rate limit, quota or pagination cap on listing, search, upload, export, SMS, email or push endpoints; client-controlled `limit` or page size; uploads without a size or type limit.
- Paid third-party calls (SMS OTP, speech-to-text, AI, maps) triggered per request without a cap: an attacker runs up the bill (SMS pumping).
- GraphQL without depth, complexity or batching limits; Cloud Functions without `maxInstances`.

## API5:2023 Broken Function Level Authorization

- Admin or internal routes (`/admin`, `/internal`, `/debug`, `/v1/users/{id}/role`) reachable with a normal user token; authorization decided by a header or a claim the client sets.
- Callable Cloud Functions or edge functions that do not check `context.auth` or the caller's role; HTTP functions open to unauthenticated invocation.
- A feature hidden in the app but enabled on the server for everyone.

## API6:2023 Unrestricted Access to Sensitive Business Flows

- In-app purchases and subscriptions unlocked on the app's word: receipts must be validated on the server with Apple (App Store Server API) and Google (Play Developer API), bound to the user, and server notifications must update entitlements.
- Prices, discounts, quantities, scores or rewards computed on the device and accepted by the server; referral, coupon, signup and voting flows without anti-automation.
- Device attestation (Play Integrity, App Attest, Firebase App Check) missing on flows where automation is the attack, or enforced only in the app.

## API7:2023 Server Side Request Forgery

- The server fetches a URL the app sends: avatar or image import, link previews, webhooks, file import, PDF rendering. Flag it when the host is not allow-listed, redirects are followed, or internal ranges (`169.254.169.254`, `localhost`, private networks) are reachable.

## API8:2023 Security Misconfiguration

- CORS that reflects any origin with credentials, verbose errors and stack traces in responses, debug or GraphQL introspection on in production, default credentials, TLS below 1.2, missing security headers on the endpoints a WebView or the web build loads.
- Cloud configuration in the repository: Firebase rules in test mode (`allow read, write: if true` or a time-limited rule), storage buckets public, functions with broad service account roles, `.env` or service account JSON committed.
- Push notifications: an FCM server key or APNs `.p8` key in the app or the repository, a backend that sends a push to any token the client names.

## API9:2023 Improper Inventory Management

- Old API versions (`/v1` beside `/v2`) still live without the new checks, staging or preview environments sharing the production database, hosts in the app that point to test servers, undocumented endpoints the app still calls.
- Firebase projects or Supabase instances for development whose rules are open and whose data is real.

## API10:2023 Unsafe Consumption of APIs

- Data from third-party APIs (maps, product databases, payment providers, webhooks) trusted without validation: no signature check on webhooks, redirects followed blindly, responses passed to SQL, HTML or shell.
- Server-to-server calls without TLS verification or with secrets in the URL.

## Guards that stop an attack

- An authorization check on the server that ties the object to the caller (a query scoped by the authenticated user id, a voter, a rule on `request.auth.uid` for reads and writes).
- Server-side validation of the request against an explicit allow-list of fields.
- A rate limiter keyed by user and by IP in front of the endpoint, and quotas on paid providers.
- Receipts and attestation verdicts checked on the server, with a nonce.

## Sinks to grep

`request.auth != null`, `allow read, write: if true`, `{document=**}`, `request.time <`, `using (true)`, `security definer`, `anon`, `service_role`, `onCall`, `onRequest`, `context.auth`, `verifyIdToken`, `jwt.decode`, `algorithms`, `ignoreExpiration`, `limit`, `per_page`, `findById`, `findOne`, `whereId`, `req.body`, `Object.assign`, `fetch(`, `axios`, `follow_redirects`, `introspection`, `Access-Control-Allow-Origin`, `server_key`, `AuthKey_`, `.p8`, `serviceAccount`, `verifyReceipt`, `purchaseToken`, `appCheck`.
