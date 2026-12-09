-- CICAN LEAD ENGINE — PostgreSQL reference schema
-- Design artifact only. Not deployed. Review and adapt for the chosen
-- database/authentication provider before running any migration.
-- Do not put real customer data in this repository.

CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE tenants (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL CHECK (char_length(name) BETWEEN 1 AND 160),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE tenant_memberships (
  tenant_id uuid NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
  user_id uuid NOT NULL,
  role text NOT NULL CHECK (role IN ('owner', 'manager', 'staff')),
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, user_id)
);

CREATE TABLE leads (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
  service_type text NOT NULL CHECK (char_length(service_type) BETWEEN 1 AND 120),
  service_area text NOT NULL CHECK (char_length(service_area) BETWEEN 1 AND 120),
  urgency text NOT NULL DEFAULT 'routine'
    CHECK (urgency IN ('routine', 'within_48_hours', 'urgent')),
  description text NOT NULL CHECK (char_length(description) BETWEEN 1 AND 4000),
  contact_name text CHECK (contact_name IS NULL OR char_length(contact_name) <= 160),
  contact_email text CHECK (contact_email IS NULL OR char_length(contact_email) <= 254),
  contact_phone text CHECK (contact_phone IS NULL OR char_length(contact_phone) <= 40),
  preferred_contact text CHECK (preferred_contact IS NULL OR preferred_contact IN ('phone', 'email', 'either')),
  status text NOT NULL DEFAULT 'new'
    CHECK (status IN ('new', 'contacted', 'quote_sent', 'won', 'closed')),
  assigned_to uuid,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz,
  UNIQUE (tenant_id, id)
);

CREATE INDEX leads_tenant_created_idx ON leads (tenant_id, created_at DESC);
CREATE INDEX leads_tenant_status_idx ON leads (tenant_id, status);
CREATE INDEX leads_assigned_idx ON leads (tenant_id, assigned_to);

CREATE TABLE lead_events (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL,
  lead_id uuid NOT NULL,
  actor_user_id uuid,
  event_type text NOT NULL CHECK (event_type IN (
    'created', 'status_changed', 'note_added', 'follow_up_scheduled',
    'follow_up_completed', 'assigned'
  )),
  previous_status text CHECK (previous_status IS NULL OR previous_status IN ('new', 'contacted', 'quote_sent', 'won', 'closed')),
  new_status text CHECK (new_status IS NULL OR new_status IN ('new', 'contacted', 'quote_sent', 'won', 'closed')),
  note text CHECK (note IS NULL OR char_length(note) <= 2000),
  created_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (tenant_id, lead_id) REFERENCES leads(tenant_id, id) ON DELETE CASCADE
);

CREATE INDEX lead_events_tenant_lead_idx
  ON lead_events (tenant_id, lead_id, created_at DESC);

-- Required before production:
-- 1. Add provider-specific foreign keys from user_id/actor_user_id to auth users.
-- 2. Enable and FORCE row-level security on every tenant-owned table.
-- 3. Create membership-aware SELECT/INSERT/UPDATE policies per role.
-- 4. Prevent clients from UPDATE/DELETE on lead_events; append events only
--    through trusted server-side code or narrowly scoped database functions.
-- 5. Validate tenant membership on every operation and never trust a
--    tenant_id supplied by the browser without checking it against the session.
-- 6. Ensure assigned_to is a member of the same tenant.
-- 7. Add a controlled retention/deletion process and test it.
-- 8. Do not expose service-role/database credentials to the browser.
