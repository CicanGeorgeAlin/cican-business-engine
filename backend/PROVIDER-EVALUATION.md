# Backend Provider Evaluation — Supabase

**Review date:** 9 December 2026  
**Decision:** Recommended candidate for the first CICAN LEAD ENGINE backend; not yet provisioned or approved for production.  
**Cost decision:** No paid plan or account has been created.

## Why Supabase is the current recommendation

Supabase combines managed PostgreSQL, authentication and row-level security in one platform. Its official region list includes **West EU (Ireland), AWS eu-west-1**. The project can therefore place its primary Postgres database, Auth service and Storage origin in Ireland, which is a practical starting point for an Ireland-first service.

Official references:
- Pricing: https://supabase.com/pricing
- Available regions: https://supabase.com/regions
- Data residency and transfers FAQ: https://supabase.com/legal/privacy-resources/data-residency-and-transfers-faq
- GDPR guide: https://supabase.com/docs/guides/security/gdpr-compliance
- Security: https://supabase.com/security

## Current published plan information

The official pricing page currently lists:

| Plan | Published price | Relevant details |
|---|---:|---|
| Free | $0/month | 500 MB database, 50,000 monthly active users, 5 GB egress; projects pause after one week of inactivity |
| Pro | From $25/month | 8 GB disk, 250 GB egress, daily backups retained for 7 days, 7-day log retention |
| Team | From $599/month | Additional organisation/security features and longer listed backup/log retention |

Prices and quotas can change. Check the live pricing page before creating a project or entering payment details.

**Recommendation:** use Free only for a fictional-data development sandbox, if desired. It is not the production recommendation: pausing after inactivity and the absence of automatic backups on Free are not appropriate assumptions for a customer-facing lead service. Do not accept real enquiries on a free sandbox. A production deployment should budget for at least the currently published Pro starting price, plus any additional compute, usage or optional services, and should only be activated after the owner explicitly approves the cost.

## Region and data-flow caveats

For an Ireland-first deployment, choose the exact region **West EU (Ireland), eu-west-1**, not a generic Europe grouping. Supabase states that the selected region hosts the primary Postgres database, Auth service and Storage objects at origin.

This is not a promise that every related data flow stays in Ireland. Supabase's data residency FAQ describes out-of-region processing for account/billing information, support, telemetry/service metadata and global content delivery. Edge Functions can run globally unless regional invocation is configured. Subprocessors and transfers must be assessed against the actual services enabled.

Choosing an Irish region is a data-location control, not proof that CICAN's application is GDPR compliant. CICAN remains responsible for its own purposes, lawful basis, notices, access controls, retention, rights handling, security and customer contracts.

## Security design for this project

- Use Supabase Auth for identity only after configuration and security review.
- Keep the Supabase service-role key and database credentials exclusively on trusted server-side systems; never put them in the GitHub Pages JavaScript bundle.
- Enable and test Row Level Security on every tenant-owned table before exposing any table through the Data API.
- Build membership-aware policies and test cross-tenant access using at least two separate test businesses.
- Use the least-privilege client key in the browser; it is not a substitute for RLS.
- Do not let a browser choose an arbitrary tenant ID and assume it is authorised.
- Do not expose public anonymous inserts to the leads table. If a public intake form is later needed, implement a narrowly scoped server-side endpoint with validation, rate limiting, spam controls and a clear privacy notice.
- Test password reset, email delivery, session expiry, account removal and staff offboarding.
- Review DPA, subprocessor list, hosting region, backups, logs, support access and international transfers before production.

## Alternatives considered

| Option | Strength | Why not selected first |
|---|---|---|
| Neon + separate auth provider | Managed Postgres with flexible compute | Requires more integration choices for authentication and tenant access |
| AWS RDS + custom auth/API | Broad infrastructure control | More setup and operational burden for a first small pilot |
| Supabase | Postgres, Auth and RLS in one integrated platform; Ireland region listed | Must validate RLS carefully; Free plan is a development sandbox, not production |

This is a fit-for-purpose engineering recommendation, not a claim that alternatives are inferior for every workload.

## Provisioning checklist

No project has been created. When the owner is ready:
1. Create/sign in to the Supabase account.
2. Create a new organisation/project with a clear CICAN-owned name.
3. Select the exact **West EU (Ireland) / eu-west-1** region.
4. Review the current plan and pricing; do not enter a paid subscription without explicit approval.
5. For a sandbox, use only fictional data and no real customer contact information.
6. Keep credentials out of GitHub. Store secrets only in appropriate environment/secret storage.
7. Apply a reviewed schema and RLS policies.
8. Test cross-tenant access, permissions, exports, deletion and backup/restore before any real pilot.

## Gate status

- Provider candidate reviewed: **complete**
- Region recommendation: **Ireland eu-west-1**
- Cost reviewed: **complete; prices may change**
- Supabase account/project created: **no**
- DPA and subprocessors reviewed for an actual deployment: **not yet**
- Schema/RLS implemented and tested in a live project: **not yet**
- Production approval: **not granted**

The next action requiring the owner's account access is creating the sandbox/project. No credentials or payment details should be shared in chat or committed to GitHub.
