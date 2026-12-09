-- CICAN LEAD ENGINE — Supabase initial migration
-- Apply ONCE to a new project using Supabase SQL Editor.
-- This creates structure and access policies only. It creates no customer records.
-- Review before execution. Never put secrets in this file or the public repository.

begin;

create table public.tenants (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(name) between 1 and 160),
  created_at timestamptz not null default now()
);

create table public.tenant_memberships (
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('owner', 'manager', 'staff')),
  created_at timestamptz not null default now(),
  primary key (tenant_id, user_id)
);

create table public.leads (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  service_type text not null check (char_length(service_type) between 1 and 120),
  service_area text not null check (char_length(service_area) between 1 and 120),
  urgency text not null default 'routine'
    check (urgency in ('routine', 'within_48_hours', 'urgent')),
  description text not null check (char_length(description) between 1 and 4000),
  contact_name text check (contact_name is null or char_length(contact_name) <= 160),
  contact_email text check (contact_email is null or char_length(contact_email) <= 254),
  contact_phone text check (contact_phone is null or char_length(contact_phone) <= 40),
  preferred_contact text check (preferred_contact is null or preferred_contact in ('phone', 'email', 'either')),
  status text not null default 'new'
    check (status in ('new', 'contacted', 'quote_sent', 'won', 'closed')),
  assigned_to uuid,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (tenant_id, id),
  constraint leads_assignee_same_tenant_fk
    foreign key (tenant_id, assigned_to)
    references public.tenant_memberships(tenant_id, user_id)
);

create index leads_tenant_created_idx on public.leads (tenant_id, created_at desc);
create index leads_tenant_status_idx on public.leads (tenant_id, status);
create index leads_assigned_idx on public.leads (tenant_id, assigned_to);

create table public.lead_events (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null,
  lead_id uuid not null,
  actor_user_id uuid references auth.users(id) on delete set null,
  event_type text not null check (event_type in (
    'created', 'status_changed', 'note_added', 'follow_up_scheduled',
    'follow_up_completed', 'assigned'
  )),
  previous_status text check (previous_status is null or previous_status in ('new', 'contacted', 'quote_sent', 'won', 'closed')),
  new_status text check (new_status is null or new_status in ('new', 'contacted', 'quote_sent', 'won', 'closed')),
  note text check (note is null or char_length(note) <= 2000),
  created_at timestamptz not null default now(),
  foreign key (tenant_id, lead_id)
    references public.leads(tenant_id, id) on delete cascade
);

create index lead_events_tenant_lead_idx
  on public.lead_events (tenant_id, lead_id, created_at desc);

-- SECURITY DEFINER membership helpers avoid recursive membership-table RLS.
-- They expose only boolean membership/role checks to the caller.
create or replace function public.is_tenant_member(p_tenant_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.tenant_memberships tm
    where tm.tenant_id = p_tenant_id
      and tm.user_id = (select auth.uid())
  );
$$;

create or replace function public.has_tenant_role(p_tenant_id uuid, p_roles text[])
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.tenant_memberships tm
    where tm.tenant_id = p_tenant_id
      and tm.user_id = (select auth.uid())
      and tm.role = any (p_roles)
  );
$$;

revoke all on function public.is_tenant_member(uuid) from public;
revoke all on function public.has_tenant_role(uuid, text[]) from public;
grant execute on function public.is_tenant_member(uuid) to authenticated;
grant execute on function public.has_tenant_role(uuid, text[]) to authenticated;

-- Every tenant-owned table is protected by RLS.
alter table public.tenants enable row level security;
alter table public.tenant_memberships enable row level security;
alter table public.leads enable row level security;
alter table public.lead_events enable row level security;

create policy tenants_select_member
on public.tenants for select to authenticated
using (public.is_tenant_member(id));

create policy memberships_select_self_or_admin
on public.tenant_memberships for select to authenticated
using (
  user_id = (select auth.uid())
  or public.has_tenant_role(tenant_id, array['owner', 'manager'])
);

create policy leads_select_member
on public.leads for select to authenticated
using (public.is_tenant_member(tenant_id));

create policy leads_insert_member
on public.leads for insert to authenticated
with check (public.is_tenant_member(tenant_id));

create policy leads_update_member
on public.leads for update to authenticated
using (public.is_tenant_member(tenant_id))
with check (public.is_tenant_member(tenant_id));

create policy lead_events_select_member
on public.lead_events for select to authenticated
using (public.is_tenant_member(tenant_id));

-- Clients may append events only as themselves, within a tenant they belong to.
create policy lead_events_insert_member_actor
on public.lead_events for insert to authenticated
with check (
  actor_user_id = (select auth.uid())
  and public.is_tenant_member(tenant_id)
);

-- No UPDATE or DELETE policies are created for lead_events: activity history is append-only.

-- Update timestamps automatically.
create or replace function public.set_lead_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

create trigger leads_set_updated_at
before update on public.leads
for each row execute function public.set_lead_updated_at();

-- Record lead creation and status changes automatically.
create or replace function public.write_lead_event()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    insert into public.lead_events
      (tenant_id, lead_id, actor_user_id, event_type, new_status)
    values
      (new.tenant_id, new.id, (select auth.uid()), 'created', new.status);
    return new;
  elsif tg_op = 'UPDATE' and old.status is distinct from new.status then
    insert into public.lead_events
      (tenant_id, lead_id, actor_user_id, event_type, previous_status, new_status)
    values
      (new.tenant_id, new.id, (select auth.uid()), 'status_changed', old.status, new.status);
  end if;
  return new;
end;
$$;

create trigger leads_write_created_event
after insert on public.leads
for each row execute function public.write_lead_event();

create trigger leads_write_status_event
after update of status on public.leads
for each row execute function public.write_lead_event();

-- Do not grant anon access. Authenticated access is constrained by RLS.
revoke all on public.tenants from anon, authenticated;
revoke all on public.tenant_memberships from anon, authenticated;
revoke all on public.leads from anon, authenticated;
revoke all on public.lead_events from anon, authenticated;

grant select on public.tenants to authenticated;
grant select on public.tenant_memberships to authenticated;
grant select, insert, update on public.leads to authenticated;
grant select, insert on public.lead_events to authenticated;

commit;

-- IMPORTANT ONBOARDING NOTE:
-- This migration intentionally does not create a tenant or promote a user to owner.
-- Tenant provisioning must be performed by a trusted server-side/admin process after
-- authentication. Never allow a browser to self-assign the owner role or insert an
-- arbitrary membership. Test with two separate authenticated users/tenants before
-- any real customer data is accepted.
