# KAIROS Creative Market

Private development branch: `creative-market-build`

## Product direction
A premium creative-services marketplace connecting customers with independent designers, developers, videographers and other creative professionals. The intended platform commission is 10% of completed projects.

## Current implementation
- Responsive marketplace refreshed to a clean white-and-blue visual system
- Eight clearly marked sample services for preview; sample creators are not real providers
- Live service discovery from Supabase
- Category filters, search and price sorting
- Service detail pages and saved-service shortlist
- Supabase email/password authentication with resend-confirmation, password-reset and password-update flows
- Signup and password-reset links return to the current site origin; the production URL must be allow-listed in Supabase Auth URL settings
- Automatic customer profile creation on signup
- Creator onboarding and public creator profiles; inserting your own creator profile safely promotes your account
- Creator service publishing, cover-image uploads, editing, pausing and republishing
- Customer project requests saved to Supabase
- Creator acceptance with agreed price, work-start and delivery status
- Customer completion confirmation
- Private project messaging between the assigned customer and creator
- Listing reports and an admin moderation queue
- Admin commission review with settle/waive controls
- Private commission ledger entry automatically created on customer-confirmed completion
- Customer and creator workspace with request history and actions
- Browser-local shortlist for guests; signed-in saved services sync to Supabase

## Backend
Marketplace backend is installed in the existing Supabase project **kairos ai** (`ceplegtjoiikikrccgns`). Existing KAIROS AI tables and the separate school registrations table were not modified.

Tables:
- `market_profiles`
- `creator_profiles`
- `market_services`
- `project_requests`
- `project_messages`
- `market_reports`
- `saved_services`
- `commission_ledger`

Storage:
- Public `market-assets` bucket for service cover images
- JPG, PNG and WebP only; 5 MB maximum
- Upload paths are scoped to each creator's user ID

Row Level Security is enabled on all marketplace tables. Data API grants use least privilege. The commission ledger is private to trusted service-role operations and authenticated admins whose Supabase Auth `app_metadata.role` is set to `admin`. The admin dashboard also uses this trusted claim for moderation.

## Email delivery requirements
The frontend can request signup verification, resend verification and password reset emails. Actual delivery is controlled by Supabase Auth. The built-in SMTP service is restricted to organization team addresses and currently limited to 2 emails per hour; configure a custom SMTP provider in Supabase Authentication > Emails > SMTP Settings before public signups. Do not disable email confirmation as a workaround. Also add the production Vercel URL to Authentication > URL Configuration as the Site URL and an allowed redirect URL.

## Commission and payment boundaries
The creator enters the agreed project price when accepting a request. When the customer confirms delivery, a database trigger records that agreed amount and calculates a 10% commission in the private ledger. The ledger entry starts as pending.

There is **no payment processing, escrow, customer-money custody, automatic settlement, or provider payout system**. Payment arrangements and commission settlement remain manual and must be agreed transparently. Do not describe the marketplace as offering payment protection.

## Testing completed so far
- Database transaction test: customer request → creator accepts with agreed amount → work starts → delivery → customer confirms → private 10% commission ledger entry. A $100 test project produced a $10 pending commission entry.
- Creator profile insert trigger tested inside a rolled-back transaction.
- Project-message access tested between customer and creator in a rolled-back transaction.
- Earlier frontend JavaScript syntax and CSS checks passed before the latest auth/UI refresh; latest deployment is READY, but the refreshed code still needs a real-browser test.
- Mocked interaction tests passed for live service discovery, service details, project request submission, creator onboarding, image upload, listing publishing/editing/pausing, agreed-price acceptance, customer completion, project chat, report submission and admin moderation/commission controls.
- Test records were rolled back and not retained.
- Public Vercel production deployment is READY at `https://kairos-creative-market-kairos-1b45.vercel.app` (manual static snapshot; Git auto-deploy is not connected).

These are database and mocked UI tests, not yet a full real-browser end-to-end test. The current production deployment is a static snapshot and does not auto-deploy from GitHub.

## Remaining launch work
1. Test real signup, email verification and sign-in in a browser.
2. Test creator image upload, listing management and project chat with two separate real test accounts.
3. Complete real-browser testing of resend verification and password recovery; then add profile editing, provider verification and support.
4. Add notifications and richer project history.
5. Build and test a trusted commission settlement and provider payout workflow.
6. Configure Auth security settings, including leaked-password protection.
7. `public.rls_auto_enable()` remains installed as an event trigger, but direct execution by PUBLIC, anon and authenticated roles has been revoked. Enable leaked-password protection in Supabase Auth settings.
8. Assign the owner admin account using `ADMIN_SETUP.md` and verify its trusted Auth claim.
9. Agree compliant payment, tax and operating arrangements for each supported country.
10. Complete desktop/mobile visual, accessibility and real-browser tests before any deployment.

## Local preview
Open `index.html` in a modern browser. The page loads Supabase JS v2 from jsDelivr and uses the project's public publishable key. Never place a Supabase secret/service-role key in browser code.
