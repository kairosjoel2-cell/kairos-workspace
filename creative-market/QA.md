# KAIROS Creative Market — QA checklist

Private branch: `creative-market-build`

## Automated/static checks completed
- [x] Inline JavaScript parses successfully.
- [x] CSS braces are balanced.
- [x] Static HTML IDs are unique.
- [x] Keyboard-accessible service cards and dialog semantics are present.
- [x] Desktop/mobile breakpoints and viewport metadata are present.
- [x] Marketplace search, category filters and sorting render in a mocked browser environment.
- [x] Live service data mapping and service detail modal pass mocked tests.
- [x] Customer project request insertion passes a mocked Supabase client test.
- [x] Creator onboarding, service publishing and image upload code paths are present.
- [x] Creator agreed-price acceptance and customer completion controls pass mocked interaction tests.
- [x] Project chat open/send flow passes mocked interaction tests.
- [x] Creator listing edit/pause/republish controls are present.
- [x] Mocked admin dashboard tests pass for report review and commission settlement controls.
- [x] User-supplied listing titles and creator names are escaped in rendered cards (XSS smoke test).
- [x] Report submission UI and admin report actions are present.

## Database tests completed
- [x] Signup trigger creates a customer profile.
- [x] Creator profile insertion safely promotes the signed-in user to creator.
- [x] Creator can insert a published listing after creator-profile onboarding.
- [x] Customer can submit a request for a published service.
- [x] Creator can accept only with an agreed project amount.
- [x] Creator can move a request through in-progress and delivered.
- [x] Customer can confirm completion.
- [x] Completion creates a private pending commission ledger row at 10%.
- [x] A $100 test project produced a $10 pending commission entry.
- [x] Customer and creator can exchange project messages.
- [x] Admin-only RLS policies are present for moderation and commission review.
- [ ] Verify admin RLS with a real owner account carrying the trusted app_metadata claim.
- [x] Commission ledger Data API grants are restricted to trusted service role and admin access.
- [x] Commission ledger is inaccessible to anon/authenticated roles and remains available to service_role.
- [x] Test users and test rows were rolled back.

## Still required before deployment
- [ ] Open the site in a real browser on desktop and mobile.
- [ ] Test real email signup, verification and login.
- [ ] Test with two independent real test accounts (one customer, one creator).
- [ ] Upload a real cover image and verify public rendering.
- [ ] Verify listing edits and pause/republish from the creator account.
- [ ] Verify chat messages remain private to the two project participants.
- [ ] Verify request lifecycle and commission ledger using real test accounts.
- [ ] Test accessibility, keyboard navigation, contrast and responsive layouts.
- [ ] Set up the trusted admin account and verify app_metadata role claims.
- [ ] Enable leaked-password protection and review Auth redirect settings.
- [ ] Complete policies, moderation, support and payment/settlement decisions.

## Deployment rule
Do not create a public deployment until every required test above has passed and launch blockers are resolved.
