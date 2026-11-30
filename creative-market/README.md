# KAIROS Creative Market

Private development branch: `creative-market-build`

## Product direction
A curated marketplace connecting customers with independent creative professionals across branding, graphic design, web design, development, video and related disciplines. Intended platform commission: 10% of completed work.

## Current implementation
- Responsive editorial-style marketplace interface
- Eight clearly marked illustrative sample services
- Live service discovery from Supabase
- Category filters, text search and price sorting
- Service detail view and saved-services shortlist
- Supabase email/password authentication
- Automatic customer profile creation on signup
- Creator onboarding and creator-profile publishing
- Creator service publishing to the live marketplace
- Creator cover-image uploads to a public image bucket with per-creator upload paths and a 5 MB image limit
- Authenticated project requests stored in Supabase
- Creator/customer request workflow: accept with agreed price, start, deliver, confirm completion
- Private 10% commission ledger entry created only when a customer confirms completion
- Customer/creator request visibility in workspace
- Private project messaging limited to the customer and assigned creator
- Creator listing management: edit details, pause and republish
- Browser-local shortlist for guests, synced for signed-in members
- Responsive mobile navigation and keyboard search shortcut

## Backend
Marketplace schema has been applied to the existing Supabase project named **kairos ai** (`ceplegtjoiikikrccgns`). Existing KAIROS AI tables and the separate school registrations table were not modified.

Marketplace tables and storage:
- Public `market-assets` bucket for service cover images (JPG, PNG, WebP; 5 MB max)

Marketplace tables:
- `market_profiles`
- `creator_profiles`
- `market_services`
- `project_requests`
- `saved_services`

- `project_messages`
- `commission_ledger`

Row Level Security is enabled on all six tables. Correlated policy references were checked and corrected. The commission ledger intentionally has no client-facing policies or grants; it is reserved for a trusted server-side settlement workflow.

## Important prototype and launch boundaries
- Sample services and sample creator names are illustrative. They are not real, verified providers and cannot receive actual enquiries.
- Live creator listings and live project requests require Supabase Auth accounts.
- Email confirmation behaviour depends on the project's Auth settings.
- No payment processing, escrow, customer-money custody, dispute handling or automatic commission settlement is implemented.
- The 10% commission rate is stored server-side. When a customer confirms completion, a database trigger records the agreed project amount and a private 10% commission entry. Settlement and proof of provider payment remain manual; never accept commission values from the browser.
- No public deployment has been made from this branch.

## Remaining work before launch
1. Test real signup, email confirmation and sign-in in a browser.
2. Test creator onboarding, listing publication, saved services and request status transitions with separate customer and creator accounts.
3. Add creator/customer dashboards with request response actions and clearer project history.
4. Add moderation, abuse reporting, provider verification, support and account recovery.
5. Add trusted server-side commission records and settlement workflow.
6. Configure auth security settings, including leaked-password protection.
7. Decide compliant payment and settlement arrangements for supported countries.
8. Run desktop and mobile visual and functional end-to-end tests.
9. Review the unrelated existing `public.rls_auto_enable()` security-definer function in the KAIROS AI project separately; it predates this marketplace work and was not changed.

## Local preview
Open `index.html` in a modern browser. The page loads Supabase JS v2 from jsDelivr and uses the project's public publishable key. Do not place a Supabase secret/service-role key in browser code.
