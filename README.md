# CICAN BUSINESS ENGINE

**CICAN LEAD ENGINE** is the first commercial product direction: a practical enquiry-capture and follow-up workflow for Irish service businesses.

## Live preview

After GitHub Pages is enabled for the `main` branch, the site will be available at:

https://cicangeorgealin.github.io/cican-business-engine/

## Current version

The first version is a static, GitHub Pages-compatible landing page with:
- Responsive marketing website
- Product explanation and proposed founding-pilot pricing
- Interactive, browser-only sample enquiry workflow
- No external libraries, paid APIs, API keys or backend services
- CICAN SVG favicon

## Important demo limitations

The enquiry simulator runs entirely in the visitor's browser. It does not submit, save, email or transmit customer information. The dashboard contains illustrative sample figures, not real business performance data. No AI integration, CRM, booking system, payment processing or automated messaging is connected yet.

These capabilities will only be introduced after customer validation, with suitable privacy, security and consent controls.

## Commercial validation

Initial pilot pricing is a hypothesis:
- €299 one-time setup
- €99/month for an agreed pilot service

The scope and price must be confirmed with each business before work starts. No results or sales uplift are guaranteed.

## Zero-investment principle

Start with free GitHub Pages hosting and plain HTML, CSS and JavaScript. Add paid infrastructure only when a validated customer requirement and revenue justify it.

## Development

Open `index.html` in a browser. No build step or package installation is required.

## Brand

CICAN BUSINESS ENGINE  
SEE BUSINESS DIFFERENTLY.

## Sales and pilot delivery

The practical customer acquisition, discovery, demonstration, pilot measurement and privacy checklist is in [SALES-AND-PILOT-PLAYBOOK.md](SALES-AND-PILOT-PLAYBOOK.md).
- Blank prospect pipeline tracker: [prospect-tracker-template.csv](prospect-tracker-template.csv). Keep it private and do not store customer personal data in the public repository.
- Maynooth prospect mini-audits: [prospecting/MAYNOOTH-MINI-AUDITS.md](prospecting/MAYNOOTH-MINI-AUDITS.md). These are public-source observations only, not verified claims about internal business processes.

## Trade workflow demonstration

Open [trade-demo.html](trade-demo.html) for a plumbing and heating example. It uses fictional sample enquiries and an in-memory pipeline so visitors can try status changes and add sample records. It does not persist or transmit information and must not be used with real customer data.

Before a real deployment, review the Irish Data Protection Commission's [SME guidance](https://www.dataprotection.ie/en/dpc-guidance/guidance-for-smes), [data security guidance](https://www.dataprotection.ie/en/organisations/know-your-obligations/data-security-guidance), and [storage limitation guidance](https://www.dataprotection.ie/en/faqs/responsibilities-data-controllers/how-long-should-personal-data-be-held-meet-obligations-imposed-gdpr). This project is not represented as GDPR-certified or legally compliant by virtue of this checklist.

## Backend architecture (design stage)

The planned secure backend, tenant/role model, API contract, release gates and draft PostgreSQL schema are documented in [backend/ARCHITECTURE.md](backend/ARCHITECTURE.md) and [backend/schema.postgres.sql](backend/schema.postgres.sql). These are design artifacts only: no backend is deployed, no authentication/database is connected, and real customer enquiries must not be entered into the current demo.
- Backend provider evaluation: [backend/PROVIDER-EVALUATION.md](backend/PROVIDER-EVALUATION.md). Supabase is the recommended candidate for an Ireland-region sandbox; no account or paid service has been created.

- Initial Supabase migration: [backend/001_initial_supabase.sql](backend/001_initial_supabase.sql). Creates tenant-scoped tables, RLS policies and append-only lead activity events. It does not create an owner account or tenant; provisioning must be performed by a trusted server-side process.
- Security hardening migration: [backend/002_protect_lead_event_history.sql](backend/002_protect_lead_event_history.sql). Removes direct authenticated inserts into the activity log so clients cannot forge events; apply after migration 001 and verify trigger writes before production.
