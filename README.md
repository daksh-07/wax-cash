# Wax&Cash

WakaWax's internal operations workspace. Next.js App Router, TypeScript, Tailwind, Radix dialogs and Supabase Auth/Postgres/private Storage. **This is an initial working vertical slice, not the complete production rollout.** See [progress and remaining scope](docs/PROGRESS.md).

## Run

Node 24 recommended. `npm ci`, copy `.env.example` to `.env.local`, then `npm run dev`. Without Supabase keys the app opens a clearly labelled, session-only demo with isolated fixtures. No demo records are sent to Supabase. With keys, all operational reads require login and active membership; saves use transactional SQL with RLS-protected reads.

## Supabase setup

1. Create/select a dedicated Supabase project. Apply `supabase/migrations/202612140001_operations.sql` in order using Supabase CLI migrations or the trusted SQL editor. Do not apply this to an unrelated project.
2. Set URL and publishable key. Keep the service-role key server-only; the web app does not use it for operations.
3. Disable public signup in Auth settings. Configure SMTP, site URL, callback allowlist and password recovery templates. Require strong passwords and enable leaked-password protection where available.
4. Bootstrap the first owner explicitly: `node --env-file=.env.local scripts/bootstrap.mjs owner nafees@example.com 'Nafees'` **Replace the example with a verified email.** Run only on a trusted operator machine. It sends an actual invitation. Names never confer privileges. Repeat with an explicitly verified owner email for another owner; `rep` and `manager` are supported. Manager capabilities are currently conservative (see limitations).
5. Set invitation/recovery templates to use `{{ .SiteURL }}/auth/callback?token_hash={{ .TokenHash }}&type=invite` (or `type=recovery`). The callback also supports PKCE code redirects. After acceptance/recovery, open More/Settings → Set / change password. Invitation acceptance and recovery must be tested with the project's actual email configuration before rollout. The current browser login accepts passwords; invitees can use recovery to establish one via the configured Auth flow.
6. Confirm the A$25 Bottle default before entry. Add effective-dated price versions in Postgres; never update existing versions. Microfibres and compensation are intentionally not enabled without confirmed rules.
7. Add site → invite rep → publish shift → rep clock in/out → submit paperwork → owner review → cash handover → recipient confirm. Clock-out and site closure are independent.

## Checks

`npm run lint`, `npm run typecheck`, `npm test`, `npm run build`. Database tests execute the migration/functions in PGlite Postgres with simulated auth identities and RLS. Supabase Storage schema is excluded from PGlite; hosted Auth/Storage needs integration verification. Browser: `npx playwright install chromium`; with local app running, `node scripts/browser-check.mjs` exercises the isolated demo. Screenshots are in [docs/screenshots](docs/screenshots).

## Operational boundaries

All amounts are integer AUD cents. UTC timestamps are stored; Sydney timezone is used for display and business dates. One organisation per identity in this release. Price is chosen on the server using shift start. Owner-controlled corrections preserve snapshots. No continuous GPS tracking, automatic pay deductions, payroll compliance claims, production deployment or real Square connection is included.
