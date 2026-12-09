# CICAN LEAD ENGINE — Isolated Development Project Setup

**Purpose:** Test the database security migrations without changing the existing Supabase project.

**Current status:** The existing project passed the nine-section read-only preflight. Migration 003 is not applied. This document does not create a Supabase project or change any database.

## 1. Create a separate Supabase project

In the Supabase Dashboard:

1. Select the CICAN organisation.
2. Choose **New project**.
3. Give it a clearly distinguishable name, such as `cican-lead-engine-dev`.
4. Choose the Ireland / West EU region if available.
5. Use a new strong database password and store it in a password manager.
6. Keep the project on the free tier while testing, subject to Supabase's current limits.
7. Do not copy production/customer data into this project.

Do not share database passwords, API keys, access tokens, or service-role keys in ChatGPT, GitHub, screenshots, or browser code.

## 2. Apply migrations in order

In the new project's SQL Editor, review and run these files one at a time, in order:

1. `backend/001_initial_supabase.sql`
2. `backend/002_protect_lead_event_history.sql`
3. `backend/003_harden_lead_access.sql`

Important:
- These scripts are for a fresh, isolated development project.
- Read each complete file before running it.
- Run each migration once.
- If any statement errors, stop and capture the exact error. Do not retry fragments or proceed to the next migration until the database state is understood.
- Migration 001 creates only CICAN tables and functions. It does not create a tenant or owner membership.
- Do not run these scripts against an existing application database just because the development project was created.

## 3. Understand the owner-provisioning dependency

Migration 001 deliberately creates no tenant and no owner membership. The membership table has no client INSERT/UPDATE/DELETE policy. This is intentional: a browser user must not be able to create a tenant and grant themselves owner privileges.

A trusted provisioning mechanism is still required before authenticated runtime tests can run. Acceptable approaches include:
- a one-time administrative SQL operation in the isolated development project, using known test Auth user UUIDs; or
- a server-side provisioning function/API protected by trusted server credentials.

Never put a Supabase service-role key in:
- `index.html` or any browser JavaScript;
- a GitHub Pages repository;
- a mobile app bundle;
- public issue comments or screenshots.

Do not build or expose public self-service tenant provisioning until it has been designed and reviewed.

## 4. Runtime test identities

Use fictional identities only:
- one owner;
- one manager;
- one staff member;
- one non-member;
- ideally, one user who belongs to two separate test tenants.

Create the Auth users in the development project's Auth dashboard. Keep test credentials private. Record only the role/tenant mapping and test outcomes in the test report, not passwords or tokens.

Membership rows must be created only through the trusted administrative provisioning step. Do not grant the test users permission to edit their own role.

## 5. Runtime test gate

Use `backend/003_SECURITY_TEST_PLAN.md` and record pass/fail for every test. At minimum verify:
- owner and manager can update allowed lead fields;
- staff cannot update existing leads;
- all tenant isolation checks fail closed;
- tenant/system fields cannot be changed;
- direct authenticated writes to `lead_events` are denied;
- lead creation and status-change triggers still create the expected event rows;
- `updated_at` is maintained automatically;
- `books` and `ai_usage` are not present or modified by the isolated CICAN-only migrations.

Do not treat catalog queries or a successful SQL execution as runtime security proof.

## 6. After tests

Keep the development project separate. Do not merge the security branch, connect GitHub Pages to a live customer workflow, or accept real enquiries until runtime tests and the public-intake, privacy, retention, backup/restore and incident-handling reviews are complete.
