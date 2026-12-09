# CICAN LEAD ENGINE — Migration 003 Test Plan

**Migration:** `003_harden_lead_access.sql`  
**Branch:** `security/lead-access-hardening`  
**Status:** Prepared; not applied to Supabase; no runtime tests have passed yet.

## 1. Preconditions

Before applying migration 003:

- Confirm migrations 001 and 002 were applied successfully.
- Export or otherwise retain a recoverable backup of the current database schema.
- Confirm the current database has no unexpected lead policies or grants beyond the reviewed inventory.
- Use a non-production Supabase project or fictional test records.
- Create separate authenticated test users for owner, manager and staff, and at least one user belonging to a second tenant.
- Do not use real customer enquiry data.

## 2. Expected permissions

| Operation | Owner | Manager | Staff | Non-member |
|---|---:|---:|---:|---:|
| Read leads in own tenant | Allow | Allow | Allow | Deny |
| Create lead in own tenant | Allow | Allow | Allow | Deny |
| Update permitted lead fields | Allow | Allow | Deny | Deny |
| Change tenant ID | Deny | Deny | Deny | Deny |
| Change lead ID / created_at / deleted_at | Deny | Deny | Deny | Deny |
| Directly insert lead event | Deny | Deny | Deny | Deny |
| Read another tenant's leads | Deny | Deny | Deny | Deny |

A staff member's ability to create leads is limited to the granted intake fields. The database supplies the lead ID, initial status, assignment default, and timestamps.

## 3. Required runtime tests

Run through the application/API using real authenticated sessions for each test role. Do not simulate authorization by changing a browser-supplied user ID.

1. Owner reads a lead in their tenant — expected success.
2. Manager reads a lead in their tenant — expected success.
3. Staff reads a lead in their tenant — expected success.
4. Non-member attempts to read that lead — expected no row / denied.
5. Owner creates a lead with only granted intake fields — expected success.
6. Staff creates a lead with only granted intake fields — expected success.
7. Client attempts to set `status`, `assigned_to`, `id`, `created_at`, or `updated_at` on INSERT — expected permission denied.
8. Owner changes an allowed lead field — expected success.
9. Manager changes an allowed lead field — expected success.
10. Staff attempts to update a lead — expected permission denied.
11. User belonging to two tenants attempts to move a lead between them — expected permission denied.
12. Client attempts to change `id`, `tenant_id`, `created_at`, or `deleted_at` — expected permission denied.
13. Owner changes status — expected one corresponding `status_changed` event.
14. Lead creation — expected one `created` event.
15. After a successful update, `updated_at` changes automatically.
16. Authenticated client attempts direct INSERT/UPDATE/DELETE on `lead_events` — expected denied.
17. Confirm a lead event written by the trigger is still visible to tenant members.
18. Confirm no change to `books` or `ai_usage` schema, policies, grants, or data.

## 4. Post-migration inspection queries

### Policies

```sql
SELECT policyname, cmd, roles, qual, with_check
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename = 'leads'
ORDER BY policyname;
```

Expected lead policies:
- `leads_select_member`
- `leads_insert_member`
- `leads_update_owner_manager`

### Table-level grants

```sql
SELECT grantee, privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
  AND table_name IN ('leads', 'lead_events')
ORDER BY table_name, grantee, privilege_type;
```

### Column-level grants

```sql
SELECT grantee, column_name, privilege_type
FROM information_schema.column_privileges
WHERE table_schema = 'public'
  AND table_name = 'leads'
  AND grantee = 'authenticated'
ORDER BY privilege_type, column_name;
```

### Triggers

```sql
SELECT trigger_name, event_manipulation, action_timing, action_statement
FROM information_schema.triggers
WHERE event_object_schema = 'public'
  AND event_object_table = 'leads'
ORDER BY trigger_name, event_manipulation;
```

## 5. Release decision

Do not merge this branch or accept real customer data until:

- Migration 003 has been reviewed against the live database state immediately before execution.
- All required runtime tests pass.
- Trigger-based event creation is verified after the event-table INSERT revoke from migration 002.
- Tenant isolation is tested with separate authenticated identities.
- Authentication, public intake, rate limiting, privacy, retention, backup/restore and incident procedures are completed.

A successful SQL execution alone is not proof of application security.
