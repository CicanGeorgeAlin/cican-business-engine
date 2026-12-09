# CICAN LEAD ENGINE — Backend Architecture Decision

**Status:** Design approved for implementation planning; no backend provider selected and no real customer data accepted.

## 1. Why a separate backend is required

GitHub Pages serves static files. It is not a private database, authentication system or secure API. A browser-only form must never be treated as a production lead-management service.

The backend must provide:
- Authenticated business users and staff.
- Strict separation between each customer's records.
- Server-side validation and authorisation on every operation.
- Secure storage and controlled retention of enquiry data.
- A traceable history of status changes and follow-up actions.
- Backups, monitoring, export and deletion procedures.

## 2. Initial architecture

Use a static frontend on GitHub Pages, calling a separately hosted HTTPS API. The API authenticates each request, validates its input, checks tenant membership and then reads or writes a PostgreSQL database.

Conceptual flow:

`Customer browser → HTTPS API → Authentication + tenant authorisation → PostgreSQL`

No database secret, service-role key or private API credential may appear in HTML, JavaScript, Git history or public configuration.

## 3. Tenant and role model

- **Tenant:** one customer business; all business records belong to exactly one tenant.
- **Owner:** manages business settings, staff membership and data exports/deletion requests.
- **Manager:** manages enquiries and team workflow but cannot manage platform-wide administration.
- **Staff:** sees and updates only the enquiries permitted by the tenant's agreed access policy.
- **Platform operator:** CICAN support access must be exceptional, authorised, logged and limited to the minimum necessary.

Every lead, activity and status event is tenant-scoped. Never trust a tenant ID supplied by the browser: derive allowed tenant access from the authenticated identity and server-side membership records.

## 4. Minimum data model

See [schema.postgres.sql](schema.postgres.sql) for a draft relational schema.

Initial entities:
- tenants
- tenant_memberships
- leads
- lead_events

Avoid collecting full home addresses, sensitive personal information, identity documents, payment-card details or special-category data. Store only the information necessary to respond to the enquiry and operate the agreed workflow.

## 5. API contract (first release)

All endpoints require HTTPS and authenticated, authorised access unless explicitly identified as a public intake endpoint in a future design.

| Method | Route | Purpose |
|---|---|---|
| GET | /v1/tenants | List tenants available to the signed-in user |
| GET | /v1/tenants/{tenantId}/leads | List paginated leads for an authorised tenant |
| POST | /v1/tenants/{tenantId}/leads | Create a lead after server-side validation |
| GET | /v1/tenants/{tenantId}/leads/{leadId} | Read one authorised lead |
| PATCH | /v1/tenants/{tenantId}/leads/{leadId} | Update permitted fields and status |
| GET | /v1/tenants/{tenantId}/leads/{leadId}/events | Read the lead's activity history |
| POST | /v1/tenants/{tenantId}/leads/{leadId}/events | Record a follow-up action |

Return only the fields required by the signed-in role. Use pagination, request-size limits, rate limits and generic error messages that do not disclose whether another tenant's record exists.

### Lead status values

- new
- contacted
- quote_sent
- won
- closed

Every status change must create a corresponding event containing the actor, timestamp, previous status and new status. A client must not be able to edit or delete the event history directly.

## 6. Security requirements before any real data

1. Authentication with secure session handling and account recovery.
2. Server-side authorisation for every request.
3. Database-level tenant isolation (for example, PostgreSQL row-level security where supported) in addition to API checks.
4. Input validation, output encoding, CSRF protections where cookie sessions are used, and safe CORS configuration.
5. Rate limiting and abuse protection, especially for any public intake form.
6. TLS in transit, encryption at rest provided by the selected host, and secrets stored only in server-side environment configuration.
7. No public anonymous database write access.
8. Audit logs for staff access and changes; never log full enquiry contents unnecessarily.
9. Tested backup and restore, incident response, access removal and data deletion.
10. Separate development/test and production environments using fictional data in development.

## 7. Privacy and operational requirements

Before launch, document:
- Who determines the purposes and means of processing and who acts as processor, where applicable.
- The lawful basis for each processing purpose and the privacy information shown at collection.
- Data fields, purposes, recipients, hosting locations and international transfers.
- Retention periods and a reliable deletion process, including backups where technically feasible.
- Processor contracts, access controls, security measures and incident handling.
- How data subjects can exercise their rights and how requests are routed to the responsible controller.

Do not assume that choosing an EU data centre alone makes a service GDPR-compliant. The actual provider, configuration, contracts, data flows and business roles must be assessed. This document is engineering planning, not legal advice or a compliance certification.

## 8. Hosting decision gate

Do not connect a real business until a provider is selected and its current terms, data-processing agreement, region availability, backup model, security controls, pricing and free-tier limitations are checked.

The first version should use a managed PostgreSQL service with authentication and row-level security, if the selected service can meet the requirements above. Keep the frontend independent of the provider by calling our own documented API contract.

## 9. Release gates

- **Gate A — Design:** schema, roles, routes and data flows reviewed.
- **Gate B — Sandbox:** authentication, tenant isolation and CRUD tested using fictional data.
- **Gate C — Security:** cross-tenant access tests, abuse tests, backup/restore and deletion tests pass.
- **Gate D — Pilot readiness:** privacy information, processor terms, retention, support and incident procedures agreed.
- **Gate E — Production:** only then accept genuine enquiries.

**Current state:** Gate A draft prepared. Gates B–E are not complete. The current trade demo remains browser-only and must not be used to collect real customer data.
