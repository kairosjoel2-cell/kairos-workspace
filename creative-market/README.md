# KAIROS Creative Market

Private development branch: `creative-market-build`

## Product direction
A curated global-ready marketplace connecting customers with independent creative professionals across branding, graphic design, web design, development, video and related disciplines. The intended platform commission is 10% of completed work.

## Current implementation
- Responsive editorial-style marketplace interface
- Eight sample services and sample creator identities
- Category filters, text search and price sorting
- Service detail view and saved-services shortlist
- Project request form and creator-interest form
- Browser-local persistence for prototype interactions
- Mobile navigation and keyboard search shortcut

## Prototype boundary — important
The current HTML preview is a front-end prototype. Its requests and creator interest forms save to the current browser only. They do not create accounts, contact creators or send email. There is no live payment flow and no money is collected or held. Sample profiles, ratings and service listings are illustrative, not verified marketplace participants.

## Backend design
`schema.sql` defines a proposed Supabase schema with Row Level Security for profiles, creator profiles, services, project requests, saved services and a private commission ledger. It has **not** been applied to any Supabase project. The existing Supabase projects contain other KAIROS and school-admissions data, so this schema must only be applied to a dedicated marketplace database after the target project is agreed.

## Launch blockers
1. Choose or provision a dedicated database and connect Supabase Auth.
2. Build authenticated customer and creator dashboards.
3. Connect service publishing, project requests and saved services to the database.
4. Add moderation, reporting, account verification and support workflows.
5. Add a trusted server-side commission ledger workflow; never trust browser-submitted commission values.
6. Decide compliant payment and settlement arrangements. The prototype does not provide escrow or payment protection.
7. Run end-to-end tests on desktop and mobile before any deployment.

## Local preview
Open `index.html` in a modern browser. The current prototype has no build step.
