-- CICAN LEAD ENGINE — Migration 002: protect activity history
-- Apply after 001_initial_supabase.sql.
-- Removes direct client event insertion. Lead creation/status triggers remain
-- responsible for writing their own system events through the SECURITY DEFINER
-- trigger function created in migration 001.

begin;

drop policy if exists lead_events_insert_member_actor
  on public.lead_events;

revoke insert on public.lead_events from anon, authenticated;

-- Keep authenticated reads under the existing tenant-scoped SELECT policy.
-- No client UPDATE or DELETE privileges/policies are granted.

commit;

-- After applying, verify:
-- SELECT grantee, privilege_type
-- FROM information_schema.role_table_grants
-- WHERE table_schema = 'public'
--   AND table_name = 'lead_events'
-- ORDER BY grantee, privilege_type;
--
-- Authenticated should have SELECT only, not INSERT/UPDATE/DELETE.
-- System trigger writes should still work because write_lead_event()
-- is SECURITY DEFINER and is owned by the database migration owner.
