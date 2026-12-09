-- CICAN LEAD ENGINE — Migration 003: harden lead access
-- Apply only after migrations 001 and 002.
--
-- Intended policy:
--   * Tenant members may read leads in their tenant.
--   * Tenant members may create leads, but cannot choose system fields,
--     status, or assignee during direct client INSERT.
--   * Owners and managers may update permitted business/workflow fields.
--   * Staff may read and create leads but cannot directly update existing leads.
--   * A lead's id, tenant_id, created_at and deleted_at cannot be changed
--     through ordinary UPDATE operations.
--   * updated_at remains managed by the existing timestamp trigger.
--   * lead_events remains client read-only; existing SECURITY DEFINER
--     triggers continue to create system events.
--
-- This migration does not modify tenants, tenant_memberships, books,
-- ai_usage, authentication settings, or any customer records.
--
-- Review the policy below against the intended product workflow before
-- applying. Test with separate owner, manager, staff and second-tenant users.

begin;

-- Replace the broad "any tenant member may update" policy.
drop policy if exists leads_update_member on public.leads;

create policy leads_update_owner_manager
on public.leads
for update
to authenticated
using (
  public.has_tenant_role(tenant_id, array['owner', 'manager'])
)
with check (
  public.has_tenant_role(tenant_id, array['owner', 'manager'])
);

-- Remove broad table-level write privileges, then grant only the columns
-- required for the first release. Existing SELECT access is preserved.
revoke insert, update, delete on public.leads from anon, authenticated;

grant insert (
  tenant_id,
  service_type,
  service_area,
  urgency,
  description,
  contact_name,
  contact_email,
  contact_phone,
  preferred_contact
)
on public.leads to authenticated;

grant update (
  service_type,
  service_area,
  urgency,
  description,
  contact_name,
  contact_email,
  contact_phone,
  preferred_contact,
  status,
  assigned_to
)
on public.leads to authenticated;

-- Defence in depth: reject changes to lead identity, tenant ownership,
-- original creation time, and deletion marker even if a future grant
-- accidentally exposes one of these columns.
create or replace function public.prevent_lead_system_fields_change()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.id is distinct from old.id
     or new.tenant_id is distinct from old.tenant_id
     or new.created_at is distinct from old.created_at
     or new.deleted_at is distinct from old.deleted_at then
    raise exception 'Lead system fields cannot be changed'
      using errcode = '42501';
  end if;

  return new;
end;
$$;

revoke all on function public.prevent_lead_system_fields_change()
  from public, anon, authenticated;

drop trigger if exists leads_guard_system_fields on public.leads;

-- Trigger names sort alphabetically for triggers with the same timing/event.
-- "guard" runs before the existing "set_updated_at" trigger.
create trigger leads_guard_system_fields
before update on public.leads
for each row
execute function public.prevent_lead_system_fields_change();

commit;

-- POST-APPLY VERIFICATION (run separately in SQL Editor):
--
-- 1. Confirm lead policies:
-- SELECT policyname, cmd, roles, qual, with_check
-- FROM pg_policies
-- WHERE schemaname = 'public' AND tablename = 'leads'
-- ORDER BY policyname;
--
-- Expected UPDATE policy: leads_update_owner_manager.
-- leads_select_member and leads_insert_member should remain.
--
-- 2. Confirm table grants:
-- SELECT grantee, privilege_type
-- FROM information_schema.role_table_grants
-- WHERE table_schema = 'public' AND table_name = 'leads'
-- ORDER BY grantee, privilege_type;
--
-- 3. Confirm column grants:
-- SELECT grantee, column_name, privilege_type
-- FROM information_schema.column_privileges
-- WHERE table_schema = 'public' AND table_name = 'leads'
--   AND grantee = 'authenticated'
-- ORDER BY privilege_type, column_name;
--
-- 4. Confirm triggers:
-- SELECT trigger_name, event_manipulation, action_timing, action_statement
-- FROM information_schema.triggers
-- WHERE event_object_schema = 'public' AND event_object_table = 'leads'
-- ORDER BY trigger_name, event_manipulation;
--
-- 5. Runtime tests are still required:
--   * owner can update a lead in their tenant;
--   * manager can update a lead in their tenant;
--   * staff cannot update an existing lead;
--   * members cannot read or write another tenant's lead;
--   * a user who belongs to two tenants cannot move a lead between them;
--   * a status update still creates a lead_events row;
--   * updated_at still changes automatically;
--   * direct client INSERT cannot set status, assigned_to, timestamps or id.
--
-- Do not accept real customer data until runtime tests and the remaining
-- authentication, public-intake, privacy, retention and backup checks pass.
