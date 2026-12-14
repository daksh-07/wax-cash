# Delivery status

## Implemented

- Responsive owner workspace and rep Today flow; sidebar, mobile bottom navigation, accessible Radix modal forms, loading feedback, empty states and disconnected service states.
- Supabase password sign-in/session cookies, authenticated route handlers, active membership gate, organisation RLS. Privileged writes only through transactional security-definer RPC with explicit owner checks; public direct writes have no policies.
- Owner site creation, published shift assignment with overlap detection and durable deduplicated notification records.
- Explicit attendance with server receipt/device/capture timestamps, GPS accuracy and distance-based uncertainty, unavailable/offline classification, unique request key, one active shift per person, serialized state transitions. Clock-out never closes a site. Separate owner site closure records remaining active reps.
- Bottle-only aggregate daily report; historical price selected server-side, integer cent reconciliation, cash/card/counted cash distinct, stock fields. Submitted/under-review/correction/approved statuses; correction snapshots preserved, approved records immutable. Paperwork never mutates attendance.
- Cash handovers with authenticated recipient confirmation; security-invoker cash custody view excludes unconfirmed transfers and does not add revenue.
- Organisation announcements and acknowledgement records; availability notes. CSV of stored report figures, browser print/PDF. Private receipt bucket with per-user upload/read policy (upload UI not implemented).
- Explicit trusted-admin invitation/bootstrap script, CI, .env example, domain/Postgres tests, demo browser checks and screenshots.

## Remaining scope (not working / not production ready)

1. Auth invitation acceptance/password establishment and recovery/password UI need end-to-end hosted verification. Owner administration UI for invitations, deactivation, permissions and password change is missing. Bootstrap script requires trusted service credentials.
2. Manager staff/site grants and configurable finance permission enforcement are not implemented; managers cannot perform privileged mutations. Owner and own-rep access are the supported roles. Multi-organisation identities are deliberately prevented.
3. Today selects an active or next assigned shift. Dashboard assignments use Sydney start dates; crossing-midnight coverage still needs refinement. Filters, sorting, roster drafts/change acknowledgements/edit history/conflict availability checks are missing. Schedule entries require explicit ISO timezone offsets.
4. Offline queue/retry and autosaved drafts, upload UI and retries, unscheduled attendance, forgotten clock-out workflow, attendance review/correction UI, late/early flags, location retention jobs are missing. Offline is supported by the RPC model and tests, not the browser queue. Network errors require manual retry. No PWA/background tracking/push.
5. Multi-product report lines, microfibres, authorised discounts/refunds, detailed stock transfers, physical cash reconciliation and financial dashboards need completion. Report aggregate is current source of truth; the payment table is not counted in reports. No imported records exist. Preventing future import double counting needs a reconciliation linkage schema.
6. Cash custody view is shown on Cash & stock, not yet the owner dashboard. No cash balance enforcement on handover creation. Recipient confirmation is enforced by the database. Negative custody estimates can exist and require review.
7. Site leads cannot close sites yet; only owners can. Closure modal warns generically; live active-staff confirmation UI and closure status dashboard are missing.
8. Announcements are organisation-wide only; priority/expiry fields exist but targeting/expiry filtering/ack status UI is missing. Notifications are recorded but the Inbox currently renders announcements only. Reminder jobs and roster edits are not implemented.
9. Square OAuth/token encryption/refresh/import/backfill/webhook/reconciliation are **not implemented**. Screens truthfully show disconnected; official docs researched, design below. No fabricated sync/payment data.
10. Weekly report grouping, invoices/statements, compensation configuration, effective-dated site fee allocation and detailed report export are missing. Current CSV is raw daily report export; no profit/pay estimates.

## Before staff rollout

Complete the above workflows and hosted integration tests; security review RLS/functions and recovery sessions; verify workplace monitoring notice/consent obligations for each Australian jurisdiction with an appropriate adviser. Publish a location privacy notice, define retention/deletion access rules, and configure a retention job. Explicit GPS captures show a device at a time and do not prove continuous work. Never collect off-shift location. Shared devices should sign out; no operational data is persisted by browser storage in this release.

## Verification

Local lint, TypeScript, production build, domain and PGlite tests. PGlite runs auth fixture identities to validate private report denial, duplicate attendance requests/state transitions, separate device/receipt times, clock-out/site independence, paperwork/attendance independence, correction revision preservation and approved immutability. Domain tests cover AUD reconciliation and Sydney DST dates. Demo browser script covers actual components at desktop 1440 and mobile 360/390. Hosted Supabase Auth/Storage and real multi-user sessions are untested due to absent credentials. Square, refunds, roster edits/reminders and invoice exports cannot be tested because they are not implemented.
