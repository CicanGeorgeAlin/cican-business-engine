# CICAN LEAD ENGINE — Migration 003 Apply & Verify Runbook

**Status:** Instructions only. Migration 003 has not been applied to Supabase.

## Important decision

Do not apply migration 003 to a live project until the read-only preflight results have been reviewed. The migration changes authenticated lead-write privileges and the UPDATE policy. It is not a harmless metadata-only change.

## Stage 1 — Preflight

1. Open `003_PREFLIGHT_READ_ONLY.sql` on this branch.
2. Run each SELECT statement separately in the Supabase SQL Editor.
3. Export each result as CSV.
4. Compare the results with the expected baseline recorded in the security review.
5. Stop if policies, grants, triggers, functions, table counts, or unrelated tables differ unexpectedly.

Do not paste the whole file as one query: run one SELECT at a time so each result is easy to identify and export.

## Stage 2 — Decide where to test

Preferred: use a separate Supabase development project with the same migrations and configuration. Use fictional data only.

If a separate project is not available, do not treat the current project as a safe test environment merely because it currently has no lead rows. Confirm there are no other applications depending on the CICAN tables and take a recoverable backup first.

## Stage 3 — Apply migration 003

Only after preflight is reviewed and a test environment is confirmed:

1. Open `003_harden_lead_access.sql`.
2. Read the entire file before execution.
3. Paste the complete migration into SQL Editor.
4. Run once.
5. If any error appears, stop. Do not repeatedly rerun fragments or manually patch individual statements. Capture the exact error and reconcile the database state first.

The migration is transactional. A normal SQL error should roll back the transaction, but verify the resulting policies and grants rather than assuming.

## Stage 4 — Static verification

Run the verification SELECT statements at the bottom of `003_harden_lead_access.sql`, one at a time.

Expected:
- Lead SELECT policy remains tenant-scoped.
- Lead INSERT policy remains tenant-scoped.
- Lead UPDATE policy is `leads_update_owner_manager`.
- Authenticated lead INSERT is restricted to the listed intake columns.
- Authenticated lead UPDATE is restricted to the listed editable columns.
- `leads_guard_system_fields`, `leads_set_updated_at`, `leads_write_created_event`, and `leads_write_status_event` exist.
- Authenticated users retain SELECT only on `lead_events`.
- `books` and `ai_usage` remain unchanged.

Static catalog checks do not prove row-level security behaviour. Runtime tests are mandatory.

## Stage 5 — Runtime tests (requires test identities)

Create separate authenticated identities for owner, manager and staff using Supabase Auth. Provision tenant and membership rows only through a trusted administrative process. Never give the browser a service-role key and never let a user self-assign the owner role.

Use two test tenants and at least one identity that belongs to both tenants. Create fictional leads through authenticated sessions.

Run the complete matrix in `003_SECURITY_TEST_PLAN.md`. Record the result of every test. In particular:
- owner and manager update succeeds;
- staff update fails;
- cross-tenant read/write fails;
- changing tenant_id fails;
- direct event insert fails;
- lead creation and status-change triggers still create exactly the expected events;
- updated_at is maintained by its trigger.

## Stage 6 — Release gate

Do not merge the branch, connect the website to this database, or accept real customer enquiries until all runtime tests pass and authentication, public intake, rate limiting, privacy, retention, backups, restore, and incident handling have been reviewed.

A successful SQL run is not a security certification.
