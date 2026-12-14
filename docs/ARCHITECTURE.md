# Architecture and integration notes

The Next.js server builds a per-request Supabase SSR client using session cookies; getUser verifies identities. The anonymous publishable key does not bypass RLS. Reads respect org/own-data policies. Writes call operate(operation,payload,request_key). The function locks per authenticated user, verifies active membership, checks owner permissions and cross-tenant foreign references, and writes an audit record in the same transaction. Request UUID results are persisted for replay. Each user is restricted to one organisation until explicit tenant selection is implemented. Managers currently receive own-data access and no privileged operations rather than broad access.

Attendance uses append-only events and a unique per-person active-state row. Receipt timestamps default to database time. GPS distance/accuracy evaluation happens on the server. Browser event time never replaces server receipt time. Cash balances use sales cash plus confirmed incoming minus confirmed outgoing; revenue remains report sales only. Aggregate reporting is the sole active revenue source. A future Square reconciliation must link imported payments to report tenders before counting them, not sum both independently.

## Square research (14 December 2026)

Official sources consulted:
- https://developer.squareup.com/docs/oauth-api/overview
- https://developer.squareup.com/docs/webhooks/step3validate
- https://nextjs.org/docs/app/getting-started/installation
- https://supabase.com/docs/guides/auth/server-side/nextjs

Installed compatible packages are pinned in package-lock.json (Next 16.5.1, React 19.3.1, Tailwind 4.3.5, Supabase JS 2.120.0 / SSR 0.12.7). Next's bundled route-handler docs were also consulted.

Square implementation is pending confirmation of account model: separate merchants versus one merchant with team/device attribution. For separate merchants, use per-seller OAuth authorization state bound to the authenticated member, minimum read scopes for payments/orders and needed merchant/location metadata, encrypted tokens in a server-only schema, refresh rotation and revocation. Validate webhook HMAC-SHA256 using exact configured notification URL plus raw body, constant-time signature comparison. Persist unique event and seller/payment IDs; fetch canonical payments/orders, handle status/refunds and retry/backfill cursors. Store last successful sync, disconnect errors and explicit location/staff mapping. Only map quantities from usable linked order item lines. Never divide payment amounts by catalogue price. Sandbox fixtures and signature/replay tests are required before enabling. No OAuth endpoint is exposed in this release.
