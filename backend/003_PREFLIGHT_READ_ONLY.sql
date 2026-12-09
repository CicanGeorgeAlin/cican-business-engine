-- CICAN LEAD ENGINE — Migration 003 preflight (READ ONLY)
-- Run this BEFORE applying backend/003_harden_lead_access.sql.
-- It makes no changes. Save/export each result for review.
--
-- STOP if any expected object is missing or any unexpected policy/grant appears.

-- A. Confirm the three expected lead policies before migration 003.
SELECT policyname, cmd, roles, qual, with_check
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename = 'leads'
ORDER BY policyname;

-- Expected before migration 003:
-- leads_select_member
-- leads_insert_member
-- leads_update_member
-- If any additional lead policy exists, stop and review it.

-- B. Confirm RLS is enabled on CICAN tables.
SELECT c.relname AS table_name,
       c.relrowsecurity AS rls_enabled,
       c.relforcerowsecurity AS force_rls
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname IN ('tenants', 'tenant_memberships', 'leads', 'lead_events')
  AND c.relkind = 'r'
ORDER BY c.relname;

-- C. Confirm current lead table-level grants.
SELECT grantee, privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
  AND table_name = 'leads'
ORDER BY grantee, privilege_type;

-- D. Confirm lead column-level grants.
SELECT grantee, column_name, privilege_type
FROM information_schema.column_privileges
WHERE table_schema = 'public'
  AND table_name = 'leads'
ORDER BY grantee, privilege_type, column_name;

-- E. Confirm event table grants and policies.
SELECT grantee, privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
  AND table_name = 'lead_events'
ORDER BY grantee, privilege_type;

SELECT policyname, cmd, roles, qual, with_check
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename = 'lead_events'
ORDER BY policyname;

-- Expected after migration 002:
-- authenticated has SELECT only on lead_events.
-- lead_events_select_member is the only client policy.

-- F. Confirm required lead triggers.
SELECT trigger_name, event_manipulation, action_timing, action_statement
FROM information_schema.triggers
WHERE event_object_schema = 'public'
  AND event_object_table = 'leads'
ORDER BY trigger_name, event_manipulation;

-- Expected before migration 003:
-- leads_set_updated_at
-- leads_write_created_event
-- leads_write_status_event

-- G. Confirm helper functions and their security settings.
SELECT n.nspname AS schema_name,
       p.proname AS function_name,
       p.prosecdef AS security_definer,
       p.proconfig AS function_settings,
       pg_get_userbyid(p.proowner) AS function_owner
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'is_tenant_member',
    'has_tenant_role',
    'set_lead_updated_at',
    'write_lead_event'
  )
ORDER BY p.proname;

-- H. Confirm the target database contains no unexpected lead rows.
-- This query returns counts only, not contact details.
SELECT
  (SELECT count(*) FROM public.tenants) AS tenant_count,
  (SELECT count(*) FROM public.tenant_memberships) AS membership_count,
  (SELECT count(*) FROM public.leads) AS lead_count,
  (SELECT count(*) FROM public.lead_events) AS lead_event_count;

-- I. Confirm no CICAN schema objects have been added to unrelated tables.
-- This is a simple inventory; compare with the previously reviewed baseline.
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_name IN ('books', 'ai_usage')
ORDER BY table_name;

-- Preflight is acceptable only if:
-- 1. Expected policies, grants, triggers and functions match the reviewed baseline.
-- 2. RLS is enabled for all four CICAN tables.
-- 3. No unexplained lead records exist.
-- 4. books and ai_usage remain present and are not targeted by migration 003.
-- Any mismatch means STOP and reconcile before applying migration 003.
